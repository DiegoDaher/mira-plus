import db from '@adonisjs/lucid/services/db'
import Seat, { SEAT_SURCHARGE, SEAT_TYPES } from '#models/seat'
import ShowtimeQuery, { type ShowtimeFilters } from '#queries/showtime_query'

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
}
