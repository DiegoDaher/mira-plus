import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { DateTime } from 'luxon'
import ConflictException from '#exceptions/conflict_exception'
import Movie from '#models/movie'
import Seat, { SEAT_SURCHARGE, SEAT_TYPES } from '#models/seat'
import Showtime, { CINEMA_ZONE, type ShowtimeLanguage } from '#models/showtime'
import ShowtimeQuery, {
  type AdminShowtimeFilters,
  type ShowtimeFilters,
} from '#queries/showtime_query'
import { assertNoActiveReservations, fieldError } from '#services/helpers'

/** Minutes the room needs between two showtimes (cleaning, ads). */
export const CLEANING_MIN = 15

export type ShowtimeInput = {
  movieId: number
  roomId: number
  startsAt: Date
  price: number
  language: ShowtimeLanguage
}

export default class ShowtimeService {
  async list(filters: ShowtimeFilters) {
    return ShowtimeQuery.filtered(filters)
  }

  /** 404 (E_ROW_NOT_FOUND) when the showtime does not exist. */
  async find(id: number) {
    return ShowtimeQuery.byId(id).firstOrFail()
  }

  /**
   * Requirement 15: seat availability of a showtime. Every seat of the room with its
   * price (showtime price + type surcharge) and whether it is already taken.
   */
  async seatMap(id: number) {
    const showtime = await this.find(id)
    const seats = await Seat.query()
      .where('room_id', showtime.roomId)
      .orderBy('row')
      .orderBy('number')
    const takenRows: { seat_id: number }[] = await db
      .from('reservation_seats')
      .where('showtime_id', showtime.id)
      .select('seat_id')
    const taken = new Set(takenRows.map((r) => r.seat_id))
    const priceOf = (type: keyof typeof SEAT_SURCHARGE) => showtime.price + SEAT_SURCHARGE[type]

    return {
      showtime,
      rows: [...new Set(seats.map((s) => s.row))],
      columns: Math.max(0, ...seats.map((s) => s.number)),
      prices: Object.fromEntries(SEAT_TYPES.map((t) => [t, priceOf(t)])),
      seats: seats.map((s) => ({
        id: s.id,
        row: s.row,
        number: s.number,
        label: s.label,
        type: s.type,
        price: priceOf(s.type),
        status: taken.has(s.id) ? 'taken' : 'available',
      })),
    }
  }

  /** Requirement 17 (admin): paginated schedule of any cinema/day. */
  async adminList(filters: AdminShowtimeFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 50, ...rest } = filters
    return ShowtimeQuery.admin(rest).paginate(page, perPage)
  }

  async create(input: ShowtimeInput) {
    const id = await db.transaction(async (trx) => {
      const showtime = new Showtime().useTransaction(trx)
      showtime.merge({ ...input, startsAt: DateTime.fromJSDate(input.startsAt, { zone: 'utc' }) })
      await this.assertSchedule(showtime, trx)
      await showtime.save()
      return showtime.id
    })
    return this.find(id)
  }

  /**
   * Price and language can always change (booked tickets keep their price).
   * Movie, room or time cannot while it has confirmed reservations (409).
   */
  async update(id: number, input: Partial<ShowtimeInput>) {
    await db.transaction(async (trx) => {
      const showtime = await Showtime.query({ client: trx })
        .where('id', id)
        .forUpdate()
        .firstOrFail()
      const { startsAt, ...rest } = input
      showtime.merge({
        ...rest,
        ...(startsAt && { startsAt: DateTime.fromJSDate(startsAt, { zone: 'utc' }) }),
      })
      const moved = ['movieId', 'roomId', 'startsAt'].some(
        (key) => showtime.$dirty[key] !== undefined
      )
      if (moved) {
        const [{ total }] = await trx
          .from('reservations')
          .where('showtime_id', id)
          .where('status', 'confirmed')
          .count('* as total')
        if (Number(total) > 0) {
          throw new ConflictException(
            'Esta función ya tiene reservas confirmadas: solo puedes cambiar el precio o el idioma',
            [
              {
                rule: 'active_reservations',
                message: `${total}`,
                meta: { reservations: Number(total) },
              },
            ]
          )
        }
        await this.assertSchedule(showtime, trx)
      }
      await showtime.save()
    })
    return this.find(id)
  }

  async delete(id: number) {
    const showtime = await Showtime.findOrFail(id)
    await assertNoActiveReservations({ showtimeId: id }, 'esta función')
    await showtime.delete()
  }

  /**
   * 422 on startsAt when it is in the past or overlaps another showtime of the same room
   * (each one takes the movie's duration plus CLEANING_MIN).
   */
  private async assertSchedule(showtime: Showtime, trx: TransactionClientContract) {
    if (showtime.startsAt <= DateTime.now()) {
      throw fieldError('startsAt', 'future', 'La función debe empezar en el futuro')
    }
    const movie = await Movie.findOrFail(showtime.movieId, { client: trx })
    const start = showtime.startsAt
    const end = start.plus({ minutes: movie.durationMin + CLEANING_MIN })
    // Longest movie allowed is 400 min: anything starting earlier than that cannot reach us.
    const neighbours = await Showtime.query({ client: trx })
      .where('room_id', showtime.roomId)
      .if(showtime.id, (q) => q.whereNot('id', showtime.id))
      .where(
        'starts_at',
        '>',
        start
          .minus({ minutes: 400 + CLEANING_MIN })
          .toUTC()
          .toSQL({ includeOffset: false })!
      )
      .where('starts_at', '<', end.toUTC().toSQL({ includeOffset: false })!)
      .preload('movie', (m) => m.select('id', 'title', 'duration_min'))
    const clash = neighbours.find(
      (other) => other.startsAt.plus({ minutes: other.movie.durationMin + CLEANING_MIN }) > start
    )
    if (clash) {
      const at = clash.startsAt.setZone(CINEMA_ZONE).toFormat('dd/LL HH:mm')
      throw fieldError(
        'startsAt',
        'overlap',
        `La sala ya tiene «${clash.movie.title}» a las ${at}; deja ${CLEANING_MIN} min de limpieza entre funciones`
      )
    }
  }
}
