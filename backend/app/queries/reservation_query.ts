import { DateTime } from 'luxon'
import Reservation from '#models/reservation'

export type ReservationScope = 'upcoming' | 'past'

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
}
