import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import MovieService from '#services/movie_service'
import {
  createMovieValidator,
  listMoviesValidator,
  searchMoviesValidator,
  showMovieValidator,
  updateMovieValidator,
} from '#validators/movie'

/**
 * Controllers only coordinate: validate → call service → respond.
 * Public: index, upcoming, search, show. Admin (auth + role): store, update, destroy.
 */
@inject()
export default class MoviesController {
  constructor(private movieService: MovieService) {}

  async index({ request }: HttpContext) {
    const filters = await request.validateUsing(listMoviesValidator, {
      data: request.qs(),
    })
    return this.movieService.list(filters)
  }

  /**
   * GET /movies/upcoming — shortcut for ?upcoming=true (soonest first).
   */
  async upcoming({ request }: HttpContext) {
    const filters = await request.validateUsing(listMoviesValidator, {
      data: request.qs(),
    })
    return this.movieService.list({ ...filters, upcoming: true })
  }

  /**
   * GET /movies/search?q= — required text, partial match, best matches first.
   * Accepts the same genre/year/upcoming/page filters as the list.
   */
  async search({ request }: HttpContext) {
    const filters = await request.validateUsing(searchMoviesValidator, {
      data: request.qs(),
    })
    return this.movieService.list({ sort: 'relevance', ...filters })
  }

  async show({ request }: HttpContext) {
    const { params } = await request.validateUsing(showMovieValidator)
    return { data: await this.movieService.findOrFail(params.id) }
  }

  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(createMovieValidator)
    return response.created({ data: await this.movieService.create(data) })
  }

  async update({ request }: HttpContext) {
    const { params } = await request.validateUsing(showMovieValidator)
    const data = await request.validateUsing(updateMovieValidator)
    return { data: await this.movieService.update(params.id, data) }
  }

  async destroy({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(showMovieValidator)
    await this.movieService.delete(params.id)
    return response.noContent()
  }
}
