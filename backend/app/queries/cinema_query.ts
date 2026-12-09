import Cinema from '#models/cinema'

export interface CinemaFilters {
  city?: string
}

/**
 * Requirement 13: cinemas (sucursales) with their rooms.
 */
export default class CinemaQuery {
  /** List: each cinema with its rooms (name and format) and how many there are. */
  static filtered(filters: CinemaFilters) {
    const query = Cinema.query()
      .withCount('rooms')
      .preload('rooms', (r) => r.orderBy('name'))
    if (filters.city) query.where('city', filters.city)
    return query.orderBy('city').orderBy('name')
  }

  /** Detail: rooms with their capacity broken down by seat type. */
  static byId(id: number) {
    return Cinema.query()
      .where('id', id)
      .withCount('rooms')
      .preload('rooms', (r) =>
        r
          .withCount('seats')
          .withCount('seats', (s) => s.where('type', 'vip').as('vip_count'))
          .withCount('seats', (s) => s.where('type', 'accessible').as('accessible_count'))
          .orderBy('name')
      )
  }
}
