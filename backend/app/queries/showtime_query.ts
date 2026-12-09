import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import Showtime, { CINEMA_ZONE } from '#models/showtime'

export interface ShowtimeFilters {
  movieId?: number
  cinemaId?: number
  /** Local day (YYYY-MM-DD) in the cinemas' zone. */
  date?: string
}

export interface AdminShowtimeFilters extends ShowtimeFilters {
  includePast?: boolean
}

const sql = (d: DateTime) => d.toUTC().toSQL({ includeOffset: false })!

/**
 * Requirement 14: showtimes with their movie, room and cinema, plus how many
 * seats are left. Only future showtimes are listed.
 */
export default class ShowtimeQuery {
  static withRelations() {
    return Showtime.query()
      .select('showtimes.*')
      .select(db.raw(`(${this.seatsTotalSql()}) as seats_total`))
      .select(db.raw(`(${this.seatsTotalSql()}) - (${this.seatsTakenSql()}) as seats_available`))
      .preload('movie', (m) =>
        m.select('id', 'title', 'slug', 'poster_url', 'classification', 'duration_min')
      )
      .preload('room', (r) => r.preload('cinema'))
  }

  static filtered(filters: ShowtimeFilters) {
    const query = this.withRelations().where('starts_at', '>=', sql(DateTime.now()))
    return this.applyFilters(query, filters).orderBy('starts_at').orderBy('id')
  }

  /**
   * Requirement 17 (admin): any day, past ones on demand, plus confirmed reservations.
   * Without a date or includePast only upcoming showtimes are listed.
   */
  static admin(filters: AdminShowtimeFilters) {
    const query = this.withRelations().select(
      db.raw(
        "(select count(*) from reservations where reservations.showtime_id = showtimes.id and reservations.status = 'confirmed') as reservations_count"
      )
    )
    if (!filters.includePast && !filters.date) query.where('starts_at', '>=', sql(DateTime.now()))
    return this.applyFilters(query, filters).orderBy('starts_at').orderBy('id')
  }

  private static applyFilters(
    query: ReturnType<typeof ShowtimeQuery.withRelations>,
    filters: ShowtimeFilters
  ) {
    if (filters.movieId) query.where('movie_id', filters.movieId)
    if (filters.cinemaId) {
      const cinemaId = filters.cinemaId
      query.whereHas('room', (r) => {
        r.where('cinema_id', cinemaId)
      })
    }
    if (filters.date) {
      const day = DateTime.fromISO(filters.date, { zone: CINEMA_ZONE })
      query
        .where('starts_at', '>=', sql(day.startOf('day')))
        .where('starts_at', '<', sql(day.plus({ days: 1 }).startOf('day')))
    }
    return query
  }

  static byId(id: number) {
    return this.withRelations().where('showtimes.id', id)
  }

  static seatsTotalSql() {
    return 'select count(*) from seats where seats.room_id = showtimes.room_id'
  }

  /** Seats already held by reservations of this showtime. */
  static seatsTakenSql() {
    return 'select count(*) from reservation_seats where reservation_seats.showtime_id = showtimes.id'
  }
}
