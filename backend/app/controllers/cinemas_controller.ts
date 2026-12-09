import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import CinemaService from '#services/cinema_service'
import {
  cinemaIdValidator,
  createCinemaValidator,
  listCinemasValidator,
  updateCinemaValidator,
} from '#validators/cinema'

/**
 * Requirement 13: public list and detail of cinemas (sucursales) and their rooms.
 * Requirement 17 (auth + role admin): store, update, destroy.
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

  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(createCinemaValidator)
    return response.created({ data: await this.cinemaService.create(data) })
  }

  async update({ request }: HttpContext) {
    const { params } = await request.validateUsing(cinemaIdValidator)
    const data = await request.validateUsing(updateCinemaValidator)
    return { data: await this.cinemaService.update(params.id, data) }
  }

  async destroy({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(cinemaIdValidator)
    await this.cinemaService.delete(params.id)
    return response.noContent()
  }
}
