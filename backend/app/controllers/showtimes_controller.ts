import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import ShowtimeService from '#services/showtime_service'
import {
  adminListShowtimesValidator,
  createShowtimeValidator,
  listShowtimesValidator,
  showtimeIdValidator,
  updateShowtimeValidator,
} from '#validators/showtime'

/**
 * Requirement 14: public schedule of showtimes by movie or cinema and local day.
 * Requirement 17 (auth + role admin): adminIndex, store, update, destroy.
 */
@inject()
export default class ShowtimesController {
  constructor(private showtimeService: ShowtimeService) {}

  async index({ request }: HttpContext) {
    const { date, ...filters } = await request.validateUsing(listShowtimesValidator, {
      data: request.qs(),
    })
    // VineJS parses "YYYY-MM-DD" at midnight UTC (TZ=UTC); keep it as a plain local day.
    const day = date ? DateTime.fromJSDate(date, { zone: 'utc' }).toISODate()! : undefined
    return { data: await this.showtimeService.list({ ...filters, date: day }) }
  }

  async show({ request }: HttpContext) {
    const { params } = await request.validateUsing(showtimeIdValidator)
    return { data: await this.showtimeService.find(params.id) }
  }

  /** Requirement 15: seat map with prices and availability. */
  async seats({ request }: HttpContext) {
    const { params } = await request.validateUsing(showtimeIdValidator)
    return { data: await this.showtimeService.seatMap(params.id) }
  }

  /** GET /admin/showtimes */
  async adminIndex({ request }: HttpContext) {
    const { date, ...filters } = await request.validateUsing(adminListShowtimesValidator, {
      data: request.qs(),
    })
    const day = date ? DateTime.fromJSDate(date, { zone: 'utc' }).toISODate()! : undefined
    return this.showtimeService.adminList({ ...filters, date: day })
  }

  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(createShowtimeValidator)
    return response.created({ data: await this.showtimeService.create(data) })
  }

  async update({ request }: HttpContext) {
    const { params } = await request.validateUsing(showtimeIdValidator)
    const data = await request.validateUsing(updateShowtimeValidator)
    return { data: await this.showtimeService.update(params.id, data) }
  }

  async destroy({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(showtimeIdValidator)
    await this.showtimeService.delete(params.id)
    return response.noContent()
  }
}
