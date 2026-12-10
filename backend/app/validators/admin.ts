import vine from '@vinejs/vine'
import { RESERVATION_STATUSES } from '#models/reservation'
import { RATING_MAX, RATING_MIN } from '#models/review'

/**
 * Requirement 17: admin-only listings (/api/v1/admin/*).
 */
const id = () => vine.number().withoutDecimals().positive()
const page = {
  page: vine.number().withoutDecimals().min(1).optional(),
  perPage: vine.number().withoutDecimals().range([1, 100]).optional(),
}
const search = () => vine.string().trim().minLength(1).maxLength(100).optional()

/**
 * GET /api/v1/admin/users?q=&role=&page=&perPage=  (q: name or email)
 */
export const listUsersValidator = vine.compile(
  vine.object({ q: search(), role: vine.enum(['user', 'admin']).optional(), ...page })
)

/**
 * PATCH /api/v1/admin/users/:id/role { role }
 */
export const updateRoleValidator = vine.compile(
  vine.object({
    role: vine.enum(['user', 'admin']),
    params: vine.object({ id: id() }),
  })
)

/**
 * GET /api/v1/admin/reservations?q=&status=&cinemaId=&date=&page=&perPage=
 * q: ticket code or the buyer's email. date: local day of the showtime.
 */
export const adminListReservationsValidator = vine.compile(
  vine.object({
    q: search(),
    status: vine.enum(RESERVATION_STATUSES).optional(),
    cinemaId: id().optional(),
    date: vine.date({ formats: ['YYYY-MM-DD'] }).optional(),
    ...page,
  })
)

/**
 * GET /api/v1/admin/reviews?q=&movieId=&rating=&page=&perPage=  (q: text of the comment)
 */
export const adminListReviewsValidator = vine.compile(
  vine.object({
    q: search(),
    movieId: id().optional(),
    rating: vine.number().withoutDecimals().range([RATING_MIN, RATING_MAX]).optional(),
    ...page,
  })
)

/**
 * PATCH /api/v1/admin/reservations/:id/cancel
 */
export const adminIdValidator = vine.compile(vine.object({ params: vine.object({ id: id() }) }))
