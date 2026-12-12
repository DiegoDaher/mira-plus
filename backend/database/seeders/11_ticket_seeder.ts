import { BaseSeeder } from '@adonisjs/lucid/seeders'
import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Reservation from '#models/reservation'
import Room from '#models/room'
import Seat from '#models/seat'
import Showtime from '#models/showtime'
import TicketScan from '#models/ticket_scan'
import User from '#models/user'
import ReservationService from '#services/reservation_service'
import TicketQrService, { CHECKIN_OPENS_MIN } from '#services/ticket_qr_service'

/**
 * PLUS · boleto digital con QR: data for the demo.
 * 1. user@ gets a ticket whose door is open right now (a showtime starting within the
 *    entry window). Run `node ace db:seed` again on the day of the demo for a fresh one.
 * 2. The past reservation MP-DEMO1 is marked as entered (yesterday) and the access log
 *    gets a few sample scans (valid, already used and a forged QR).
 */
export default class extends BaseSeeder {
  async run() {
    const user = await User.findByOrFail('email', 'user@miraplus.test')
    const admin = await User.findByOrFail('email', 'admin@miraplus.test')
    await this.ticketOpenNow(user)
    await this.sampleLog(admin)
  }

  private async ticketOpenNow(user: User) {
    const now = DateTime.now()
    const mine = await Reservation.query()
      .where('user_id', user.id)
      .where('status', 'confirmed')
      .whereNull('checked_in_at')
      .preload('showtime', (s) => s.preload('movie'))
    if (mine.some((r) => TicketQrService.classify(r, r.showtime, now) === 'valid')) return

    // A seeded showtime that starts soon enough for its door to be open…
    const soon = await Showtime.query()
      .where('starts_at', '>', now.plus({ minutes: 10 }).toUTC().toSQL({ includeOffset: false })!)
      .where(
        'starts_at',
        '<',
        now
          .plus({ minutes: CHECKIN_OPENS_MIN - 5 })
          .toUTC()
          .toSQL({ includeOffset: false })!
      )
      .orderBy('starts_at')
      .first()
    // …or a demo showtime 40 minutes from now.
    const showtime = soon ?? (await this.demoShowtime(now))
    if (!showtime) return

    const free = await Seat.query()
      .where('room_id', showtime.roomId)
      .where('type', 'standard')
      .whereNotIn(
        'id',
        db.from('reservation_seats').where('showtime_id', showtime.id).select('seat_id')
      )
      .orderBy('row', 'desc')
      .orderBy('number')
      .limit(2)
    if (free.length === 0) return
    await new ReservationService().create(user, {
      showtimeId: showtime.id,
      seatIds: free.map((s) => s.id),
    })
  }

  private async demoShowtime(now: DateTime) {
    const movie = await Movie.query().where('is_upcoming', false).orderBy('id').first()
    const room = await Room.query().orderBy('id').first()
    if (!movie || !room) return null
    // 40 minutes from now, rounded up to the next 5 minutes.
    const start = now.plus({ minutes: 40 }).startOf('minute')
    return Showtime.create({
      movieId: movie.id,
      roomId: room.id,
      startsAt: start.plus({ minutes: (5 - (start.minute % 5)) % 5 }).toUTC(),
      price: 75,
      language: 'sub',
    })
  }

  private async sampleLog(admin: User) {
    if (await TicketScan.query().first()) return
    const past = await Reservation.findBy('code', 'MP-DEMO1')
    if (!past) return

    const showtime = await Showtime.findOrFail(past.showtimeId)
    const entered = showtime.startsAt.minus({ minutes: 18 })
    await past.merge({ checkedInAt: entered, checkedInBy: admin.id }).save()

    const scan = (result: TicketScan['result'], method: TicketScan['method'], minutes: number) => ({
      reservationId: result === 'invalid' ? null : past.id,
      scannedBy: admin.id,
      result,
      method,
      createdAt: entered.plus({ minutes }),
    })
    await TicketScan.createMany([
      scan('valid', 'qr', 0),
      scan('already_used', 'qr', 6),
      scan('invalid', 'qr', 9),
    ])
  }
}
