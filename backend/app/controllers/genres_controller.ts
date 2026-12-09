import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import GenreService from '#services/genre_service'
import { genreIdValidator, genreValidator } from '#validators/genre'

/**
 * Public: index (with moviesCount). Admin (auth + role): store, update, destroy.
 */
@inject()
export default class GenresController {
  constructor(private genreService: GenreService) {}

  async index() {
    return { data: await this.genreService.list() }
  }

  async store({ request, response }: HttpContext) {
    const { name } = await request.validateUsing(genreValidator)
    return response.created({ data: await this.genreService.create(name) })
  }

  async update({ request }: HttpContext) {
    const { params } = await request.validateUsing(genreIdValidator)
    const { name } = await request.validateUsing(genreValidator)
    return { data: await this.genreService.update(params.id, name) }
  }

  async destroy({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(genreIdValidator)
    await this.genreService.delete(params.id)
    return response.noContent()
  }
}
