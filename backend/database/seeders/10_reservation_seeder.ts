import { BaseSeeder } from '@adonisjs/lucid/seeders'
import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Reservation from '#models/reservation'
import Room from '#models/room'
import Seat from '#models/seat'
import Showtime, { CINEMA_ZONE } from '#models/showtime'
import User from '#models/user'
import ReservationService from '#services/reservation_service'

/**
 * Requirement 15: sample bookings so the seat map and "Mis reservas" are not empty.
 * - user@: one upcoming reservation (E6, E7) and one from yesterday.
 * - admin@: four seats in the same upcoming showtime (F5–F8).
 * Skipped when user@ already has reservations.
 */
export default class extends BaseSeeder {
  async run() {
    const user = await User.findByOrFail('email', 'user@miraplus.test')
    const admin = await User.findByOrFail('email', 'admin@miraplus.test')
    if (await Reservation.findBy('user_id', user.id)) return

    const coco = await Movie.findByOrFail('slug', 'coco')
    const tomorrow = DateTime.now().setZone(CINEMA_ZONE).plus({ days: 1 }).startOf('day')
    const upcoming = await Showtime.query()
      .where('movie_id', coco.id)
      .where('starts_at', '>=', tomorrow.toUTC().toSQL({ includeOffset: false })!)
      .orderBy('starts_at')
      .first()
    if (!upcoming) return

    const seatIds = async (roomId: number, row: string, numbers: number[]) => {
      const seats = await Seat.query().where({ roomId, row }).whereIn('number', numbers)
      return seats.map((s) => s.id)
    }

    const service = new ReservationService()
    await service.create(user, {
      showtimeId: upcoming.id,
      seatIds: await seatIds(upcoming.roomId, 'E', [6, 7]),
    })
    await service.create(admin, {
      showtimeId: upcoming.id,
      seatIds: await seatIds(upcoming.roomId, 'F', [5, 6, 7, 8]),
    })

    // A screening that already happened (yesterday 19:00 local) for the "Pasadas" tab.
    const room = await Room.findOrFail(upcoming.roomId)
    const past = await Showtime.firstOrCreate(
      {
        roomId: room.id,
        startsAt: DateTime.now()
          .setZone(CINEMA_ZONE)
          .minus({ days: 1 })
          .set({ hour: 19, minute: 0, second: 0, millisecond: 0 })
          .toUTC(),
      },
      { movieId: coco.id, price: upcoming.price, language: 'sub' }
    )
    const pastSeats = await Seat.query()
      .where({ roomId: room.id, row: 'D' })
      .whereIn('number', [4, 5])
    await db.transaction(async (trx) => {
      const reservation = await Reservation.create(
        {
          userId: user.id,
          showtimeId: past.id,
          code: 'MP-DEMO1',
          status: 'confirmed',
          total: past.price * pastSeats.length,
          seatLabels: pastSeats.map((s) => s.label).join(', '),
        },
        { client: trx }
      )
      await trx
        .insertQuery()
        .table('reservation_seats')
        .multiInsert(
          pastSeats.map((s) => ({
            reservation_id: reservation.id,
            showtime_id: past.id,
            seat_id: s.id,
            price: past.price,
          }))
        )
    })
  }
}
