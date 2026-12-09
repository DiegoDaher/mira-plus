import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Room, { type RoomFormat } from '#models/room'
import Showtime, { CINEMA_ZONE, type ShowtimeLanguage } from '#models/showtime'

/**
 * Requirement 14: a week of showtimes (today + 6 days) for the movies in Cartelera.
 * Hours are local (America/Mexico_City) and stored in UTC. Re-running the seed only
 * adds the showtimes that are missing, so run it again when the week has passed.
 */
const DAYS = 7
const SLOTS: [number, number][] = [
  [13, 0],
  [15, 40],
  [18, 20],
  [21, 0],
]
const PRICE: Record<RoomFormat, number> = { '2D': 75, '3D': 95, 'IMAX': 120 }

export default class extends BaseSeeder {
  async run() {
    const movies = await Movie.query().where('is_upcoming', false).orderBy('id')
    const rooms = await Room.query().orderBy('id')
    if (movies.length === 0 || rooms.length === 0) return

    const today = DateTime.now().setZone(CINEMA_ZONE).startOf('day')
    const rows: Partial<Showtime>[] = []

    rooms.forEach((room, roomIndex) => {
      for (let day = 0; day < DAYS; day++) {
        SLOTS.forEach(([hour, minute], slot) => {
          // Stagger rooms by 15 minutes so the same cinema does not start everything at once.
          const startsAt = today
            .plus({ days: day })
            .set({ hour, minute: minute + (roomIndex % 3) * 15 })
            .toUTC()
          const language: ShowtimeLanguage = slot % 2 === 0 ? 'sub' : 'dub'
          rows.push({
            roomId: room.id,
            movieId: movies[(roomIndex * 2 + slot + day) % movies.length].id,
            startsAt,
            price: PRICE[room.format],
            language,
          })
        })
      }
    })

    const existing = await Showtime.query()
      .where('starts_at', '>=', today.toUTC().toSQL({ includeOffset: false })!)
      .select('room_id', 'starts_at')
    const taken = new Set(existing.map((s) => `${s.roomId}@${s.startsAt.toMillis()}`))
    const missing = rows.filter((r) => !taken.has(`${r.roomId}@${r.startsAt!.toMillis()}`))
    if (missing.length > 0) await Showtime.createMany(missing)
  }
}
