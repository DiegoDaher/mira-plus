import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'
import type { UserRole } from '#models/user'

/**
 * Use after `auth`:
 *   .use([middleware.auth(), middleware.role({ roles: ['admin'] })])
 * Responds 403 when the authenticated user lacks the role.
 */
export default class RoleMiddleware {
  async handle(ctx: HttpContext, next: NextFn, options: { roles: UserRole[] }) {
    const user = ctx.auth.getUserOrFail()
    if (!options.roles.includes(user.role)) {
      return ctx.response.forbidden({
        message: 'No tienes permisos para realizar esta acción',
        errors: [],
      })
    }
    return next()
  }
}
