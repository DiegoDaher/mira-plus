import vine from '@vinejs/vine'

/**
 * GET /api/v1/notifications?unread=true&page=&perPage=
 */
export const listNotificationsValidator = vine.compile(
  vine.object({
    unread: vine.boolean().optional(),
    page: vine.number().withoutDecimals().min(1).optional(),
    perPage: vine.number().withoutDecimals().range([1, 50]).optional(),
  })
)

/**
 * PATCH /api/v1/notifications/:id/read · DELETE /api/v1/notifications/:id
 */
export const notificationIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: vine.number().withoutDecimals().positive() }),
  })
)
