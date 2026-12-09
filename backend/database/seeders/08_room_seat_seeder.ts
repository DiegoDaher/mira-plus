import { BaseSeeder } from '@adonisjs/lucid/seeders'
import Cinema from '#models/cinema'
import Room, { type RoomFormat } from '#models/room'
import Seat, { type SeatType } from '#models/seat'

/**
 * Requirement 13: rooms of each cinema and their seats.
 * Layout: rows A–H; the last two rows (G, H) are VIP and the two ends of row A
 * are wheelchair spaces. Re-running the seed keeps existing seats untouched.
 */
const ROWS = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H']

const ROOMS: Record<string, { name: string; format: RoomFormat; seatsPerRow: number }[]> = {
  'mira-centro': [
    { name: 'Sala 1', format: '2D', seatsPerRow: 12 },
    { name: 'Sala 2', format: '3D', seatsPerRow: 10 },
    { name: 'Sala 3', format: 'IMAX', seatsPerRow: 14 },
  ],
  'mira-paseo': [
    { name: 'Sala 1', format: '2D', seatsPerRow: 12 },
    { name: 'Sala 2', format: '3D', seatsPerRow: 12 },
  ],
  'mira-cineteca': [
    { name: 'Sala 1', format: '2D', seatsPerRow: 10 },
    { name: 'Sala 2', format: '2D', seatsPerRow: 8 },
  ],
}

function seatType(row: string, number: number, seatsPerRow: number): SeatType {
  if (row === 'G' || row === 'H') return 'vip'
  if (row === 'A' && (number === 1 || number === seatsPerRow)) return 'accessible'
  return 'standard'
}

export default class extends BaseSeeder {
  async run() {
    for (const [slug, rooms] of Object.entries(ROOMS)) {
      const cinema = await Cinema.findByOrFail('slug', slug)
      for (const spec of rooms) {
        const room = await Room.updateOrCreate(
          { cinemaId: cinema.id, name: spec.name },
          { format: spec.format }
        )
        const existing = await Seat.query().where('room_id', room.id).count('* as total')
        if (Number(existing[0].$extras.total) > 0) continue

        await Seat.createMany(
          ROWS.flatMap((row) =>
            Array.from({ length: spec.seatsPerRow }, (_, i) => ({
              roomId: room.id,
              row,
              number: i + 1,
              type: seatType(row, i + 1, spec.seatsPerRow),
            }))
          )
        )
      }
    }
  }
}
