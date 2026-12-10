import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import { CINEMA_ZONE } from '#models/showtime'

const sql = (d: DateTime) => d.toUTC().toSQL({ includeOffset: false })!
const count = async (query: { count: (c: string) => Promise<unknown> }) => {
  const [row] = (await query.count('* as total')) as { total: number | string }[]
  return Number(row.total)
}

/**
 * Requirement 17 + "Estadísticas para administración": the panel's overview.
 * Days are local days of the cinemas (America/Mexico_City).
 */
export default class AdminStatsService {
  async overview() {
    const now = DateTime.now().setZone(CINEMA_ZONE)
    const today = now.startOf('day')
    const tomorrow = today.plus({ days: 1 })
    const weekAgo = today.minus({ days: 6 })
    const weekAhead = today.plus({ days: 7 })

    const [movies, upcomingMovies, cinemas, rooms, users, admins] = await Promise.all([
      count(db.from('movies')),
      count(db.from('movies').where('is_upcoming', true)),
      count(db.from('cinemas')),
      count(db.from('rooms')),
      count(db.from('users')),
      count(db.from('users').where('role', 'admin')),
    ])

    const [showtimesToday, upcomingShowtimes] = await Promise.all([
      count(
        db
          .from('showtimes')
          .where('starts_at', '>=', sql(today))
          .where('starts_at', '<', sql(tomorrow))
      ),
      count(db.from('showtimes').where('starts_at', '>=', sql(now))),
    ])

    // Sales of the last 7 days (by purchase day), confirmed only.
    const sales: { created_at: Date | string; total: string | number }[] = await db
      .from('reservations')
      .where('status', 'confirmed')
      .where('created_at', '>=', sql(weekAgo))
      .select('created_at', 'total')
    const days = Array.from({ length: 7 }, (_, i) => weekAgo.plus({ days: i }).toISODate()!)
    const byDay = new Map(days.map((d) => [d, { date: d, reservations: 0, revenue: 0 }]))
    for (const sale of sales) {
      const day = DateTime.fromJSDate(new Date(sale.created_at), { zone: 'utc' })
        .setZone(CINEMA_ZONE)
        .toISODate()!
      const bucket = byDay.get(day)
      if (bucket) {
        bucket.reservations += 1
        bucket.revenue += Number(sale.total)
      }
    }
    const salesByDay = [...byDay.values()]
    const todaySales = salesByDay.at(-1)!

    // Occupancy of the next 7 days: seats taken / seats offered.
    const window = (q: ReturnType<typeof db.from>) =>
      q
        .where('showtimes.starts_at', '>=', sql(now))
        .where('showtimes.starts_at', '<', sql(weekAhead))
    const [offered] = await window(
      db.from('showtimes').join('seats', 'seats.room_id', 'showtimes.room_id')
    ).count('* as total')
    const [taken] = await window(
      db
        .from('reservation_seats')
        .join('showtimes', 'showtimes.id', 'reservation_seats.showtime_id')
    ).count('* as total')
    const seatsOffered = Number(offered.total)
    const seatsTaken = Number(taken.total)

    const topMovies: { id: number; title: string; poster_url: string | null; seats: number }[] =
      await db
        .from('reservation_seats')
        .join('showtimes', 'showtimes.id', 'reservation_seats.showtime_id')
        .join('movies', 'movies.id', 'showtimes.movie_id')
        .where('showtimes.starts_at', '>=', sql(today.minus({ days: 30 })))
        .groupBy('movies.id', 'movies.title', 'movies.poster_url')
        .select('movies.id', 'movies.title', 'movies.poster_url')
        .count('* as seats')
        .orderBy('seats', 'desc')
        .limit(5)

    return {
      generatedAt: now.toISO(),
      totals: { movies, upcomingMovies, cinemas, rooms, users, admins, upcomingShowtimes },
      today: {
        showtimes: showtimesToday,
        reservations: todaySales.reservations,
        revenue: todaySales.revenue,
      },
      occupancy: {
        seatsOffered,
        seatsTaken,
        rate: seatsOffered === 0 ? 0 : Math.round((seatsTaken / seatsOffered) * 1000) / 1000,
      },
      salesByDay,
      topMovies: topMovies.map((m) => ({
        id: m.id,
        title: m.title,
        posterUrl: m.poster_url,
        seats: Number(m.seats),
      })),
    }
  }
}
