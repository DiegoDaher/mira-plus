import User, { type UserRole } from '#models/user'
import UserQuery, { type UserFilters } from '#queries/user_query'
import { fieldError } from '#services/helpers'

/**
 * Requirement 17 (admin): accounts and their role.
 */
export default class AdminUserService {
  async list(filters: UserFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 30, ...rest } = filters
    return UserQuery.filtered(rest).paginate(page, perPage)
  }

  /**
   * An admin cannot change their own role (422): it would lock them out of the panel
   * and could leave the system without administrators.
   */
  async updateRole(actor: User, id: number, role: UserRole) {
    const user = await User.findOrFail(id)
    if (user.id === actor.id) {
      throw fieldError('role', 'not_self', 'No puedes cambiar tu propio rol')
    }
    await user.merge({ role }).save()
    return UserQuery.byId(id).firstOrFail()
  }
}
