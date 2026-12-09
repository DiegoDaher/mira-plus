import User, { type UserRole } from '#models/user'

export interface UserFilters {
  q?: string
  role?: UserRole
}

/**
 * Requirement 17 (admin): accounts with their activity counters, newest first.
 */
export default class UserQuery {
  static filtered(filters: UserFilters) {
    const query = User.query()
      .withCount('reservations', (r) => r.where('status', 'confirmed').as('reservations_count'))
      .withCount('reviews')
    if (filters.q) {
      const q = `%${filters.q}%`
      query.where((w) => {
        w.whereILike('email', q).orWhereILike('full_name', q)
      })
    }
    if (filters.role) query.where('role', filters.role)
    return query.orderBy('created_at', 'desc').orderBy('id', 'desc')
  }

  static byId(id: number) {
    return this.filtered({}).where('id', id)
  }
}
