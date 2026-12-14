import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import TicketQrService from '#services/ticket_qr_service'
import { reservationIdValidator } from '#validators/reservation'
import { attendanceValidator, listScansValidator, ticketInputValidator } from '#validators/ticket'

/** VineJS gives a Date at UTC midnight; the services expect the YYYY-MM-DD it came from. */
const isoDay = (date?: Date) =>
  date ? DateTime.fromJSDate(date, { zone: 'utc' }).toISODate()! : undefined

/**
 * PLUS · boleto digital con QR.
 * Users (auth): their signed QR (show, wallet).
 * Admins (auth + role admin): validate at the door, attendance and the access log.
 */
@inject()
export default class TicketsController {
  constructor(private ticketService: TicketQrService) {}

  /** GET /reservations/:id/ticket */
  async show({ auth, request }: HttpContext) {
    const { params } = await request.validateUsing(reservationIdValidator)
    return { data: await this.ticketService.ticketFor(auth.getUserOrFail(), params.id) }
  }

  /** GET /reservations/me/tickets */
  async wallet({ auth }: HttpContext) {
    return { data: await this.ticketService.walletFor(auth.getUserOrFail()) }
  }

  /** POST /admin/tickets/verify */
  async verify({ request }: HttpContext) {
    const input = await request.validateUsing(ticketInputValidator)
    return { data: await this.ticketService.verify(input) }
  }

  /** POST /admin/tickets/check-in */
  async checkIn({ auth, request }: HttpContext) {
    const input = await request.validateUsing(ticketInputValidator)
    return { data: await this.ticketService.checkIn(auth.getUserOrFail(), input) }
  }

  /** GET /admin/tickets/attendance */
  async attendance({ request }: HttpContext) {
    const { date } = await request.validateUsing(attendanceValidator, { data: request.qs() })
    return { data: await this.ticketService.attendance(isoDay(date)) }
  }

  /** GET /admin/ticket-scans */
  async scans({ request }: HttpContext) {
    const { date, ...filters } = await request.validateUsing(listScansValidator, {
      data: request.qs(),
    })
    return this.ticketService.scans({ ...filters, date: isoDay(date) })
  }
}
