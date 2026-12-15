import { DateTime } from 'luxon'
import Reservation, { type ReservationStatus } from '#models/reservation'
import { CINEMA_ZONE } from '#models/showtime'

export type ReservationScope = 'upcoming' | 'past'

export interface AdminReservationFilters {
  /** Ticket code or the buyer's email. */
  q?: string
  status?: ReservationStatus
  cinemaId?: number
  /** Local day (YYYY-MM-DD) of the showtime. */
  date?: string
}

const now = () => DateTime.utc().toSQL({ includeOffset: false })!

/**
 * Reservations with their showtime, movie, room and cinema.
 */
export default class ReservationQuery {
  static withRelations() {
    return Reservation.query().preload('showtime', (s) =>
      s
        .preload('movie', (m) =>
          m.select('id', 'title', 'slug', 'poster_url', 'classification', 'duration_min')
        )
        .preload('room', (r) => r.preload('cinema'))
    )
  }

  /**
   * upcoming: confirmed and not started yet (soonest first).
   * past: already started or cancelled (most recent first).
   */
  static forUser(userId: number, scope: ReservationScope) {
    const query = this.withRelations()
      .select('reservations.*')
      .join('showtimes', 'showtimes.id', 'reservations.showtime_id')
      .where('reservations.user_id', userId)

    if (scope === 'upcoming') {
      query.where('reservations.status', 'confirmed').where('showtimes.starts_at', '>=', now())
      return query.orderBy('showtimes.starts_at', 'asc')
    }
    query.where((q) => {
      q.where('reservations.status', 'cancelled').orWhere('showtimes.starts_at', '<', now())
    })
    return query.orderBy('showtimes.starts_at', 'desc')
  }

  static byId(id: number) {
    return this.withRelations().where('reservations.id', id)
  }

  /** Requirement 17 (admin): every reservation with its buyer, most recent showtime first. */
  static admin(filters: AdminReservationFilters) {
    const query = this.withRelations()
      .select('reservations.*')
      .join('showtimes', 'showtimes.id', 'reservations.showtime_id')
      .preload('user', (u) => u.select('id', 'full_name', 'email'))
    if (filters.q) {
      const q = filters.q
      query.where((w) => {
        w.where('reservations.code', q.toUpperCase()).orWhereHas('user', (u) => {
          u.whereILike('email', `%${q}%`)
        })
      })
    }
    if (filters.status) query.where('reservations.status', filters.status)
    if (filters.cinemaId) {
      query
        .join('rooms', 'rooms.id', 'showtimes.room_id')
        .where('rooms.cinema_id', filters.cinemaId)
    }
    if (filters.date) {
      const day = DateTime.fromISO(filters.date, { zone: CINEMA_ZONE })
      const sql = (d: DateTime) => d.toUTC().toSQL({ includeOffset: false })!
      query
        .where('showtimes.starts_at', '>=', sql(day.startOf('day')))
        .where('showtimes.starts_at', '<', sql(day.plus({ days: 1 }).startOf('day')))
    }
    return query.orderBy('showtimes.starts_at', 'desc').orderBy('reservations.id', 'desc')
  }
}
