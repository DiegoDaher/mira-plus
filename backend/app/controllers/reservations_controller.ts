import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import ReservationService from '#services/reservation_service'
import { adminIdValidator, adminListReservationsValidator } from '#validators/admin'
import {
  createReservationValidator,
  listReservationsValidator,
  reservationIdValidator,
} from '#validators/reservation'

/**
 * Requirement 15: simulated seat reservations. Every route needs a token.
 * Requirement 17 (auth + role admin): adminIndex, adminCancel.
 */
@inject()
export default class ReservationsController {
  constructor(private reservationService: ReservationService) {}

  async store({ auth, request, response }: HttpContext) {
    const data = await request.validateUsing(createReservationValidator)
    const reservation = await this.reservationService.create(auth.getUserOrFail(), data)
    return response.created({ data: reservation })
  }

  async mine({ auth, request }: HttpContext) {
    const { scope = 'upcoming' } = await request.validateUsing(listReservationsValidator, {
      data: request.qs(),
    })
    return { data: await this.reservationService.listForUser(auth.getUserOrFail(), scope) }
  }

  async show({ auth, request }: HttpContext) {
    const { params } = await request.validateUsing(reservationIdValidator)
    return { data: await this.reservationService.find(auth.getUserOrFail(), params.id) }
  }

  async cancel({ auth, request }: HttpContext) {
    const { params } = await request.validateUsing(reservationIdValidator)
    return { data: await this.reservationService.cancel(auth.getUserOrFail(), params.id) }
  }

  /** GET /admin/reservations */
  async adminIndex({ request }: HttpContext) {
    const { date, ...filters } = await request.validateUsing(adminListReservationsValidator, {
      data: request.qs(),
    })
    const day = date ? DateTime.fromJSDate(date, { zone: 'utc' }).toISODate()! : undefined
    return this.reservationService.adminList({ ...filters, date: day })
  }

  /** PATCH /admin/reservations/:id/cancel: an admin cancels anyone's reservation. */
  async adminCancel({ auth, request }: HttpContext) {
    const { params } = await request.validateUsing(adminIdValidator)
    return {
      data: await this.reservationService.cancel(auth.getUserOrFail(), params.id, {
        asAdmin: true,
      }),
    }
  }
}
