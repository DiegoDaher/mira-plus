import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import NotificationService from '#services/notification_service'
import { listNotificationsValidator, notificationIdValidator } from '#validators/notification'

/**
 * Requirement 16: avisos of the signed-in user. Every route needs a token.
 */
@inject()
export default class NotificationsController {
  constructor(private notificationService: NotificationService) {}

  async index({ auth, request }: HttpContext) {
    const filters = await request.validateUsing(listNotificationsValidator, { data: request.qs() })
    return this.notificationService.list(auth.getUserOrFail(), filters)
  }

  async unreadCount({ auth }: HttpContext) {
    return { data: { unread: await this.notificationService.unreadCount(auth.getUserOrFail()) } }
  }

  async markRead({ auth, request }: HttpContext) {
    const { params } = await request.validateUsing(notificationIdValidator)
    return { data: await this.notificationService.markRead(auth.getUserOrFail(), params.id) }
  }

  async markAllRead({ auth }: HttpContext) {
    return { data: { updated: await this.notificationService.markAllRead(auth.getUserOrFail()) } }
  }

  async destroy({ auth, request, response }: HttpContext) {
    const { params } = await request.validateUsing(notificationIdValidator)
    await this.notificationService.delete(auth.getUserOrFail(), params.id)
    return response.noContent()
  }
}
