import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import CinemaService from '#services/cinema_service'
import { cinemaIdValidator, listCinemasValidator } from '#validators/cinema'

/**
 * Requirement 13: public list and detail of cinemas (sucursales) and their rooms.
 */
@inject()
export default class CinemasController {
  constructor(private cinemaService: CinemaService) {}

  async index({ request }: HttpContext) {
    const filters = await request.validateUsing(listCinemasValidator, { data: request.qs() })
    return { data: await this.cinemaService.list(filters) }
  }

  async show({ request }: HttpContext) {
    const { params } = await request.validateUsing(cinemaIdValidator)
    return { data: await this.cinemaService.find(params.id) }
  }
}
