import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import AdminUserService from '#services/admin_user_service'
import { listUsersValidator, updateRoleValidator } from '#validators/admin'

/**
 * Requirement 17: user administration (auth + role admin).
 */
@inject()
export default class AdminUsersController {
  constructor(private adminUserService: AdminUserService) {}

  async index({ request }: HttpContext) {
    const filters = await request.validateUsing(listUsersValidator, { data: request.qs() })
    return this.adminUserService.list(filters)
  }

  async updateRole({ auth, request }: HttpContext) {
    const { params, role } = await request.validateUsing(updateRoleValidator)
    return { data: await this.adminUserService.updateRole(auth.getUserOrFail(), params.id, role) }
  }
}
