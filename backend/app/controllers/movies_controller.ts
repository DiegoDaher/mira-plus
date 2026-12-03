import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import MovieService from '#services/movie_service'
import { listMoviesValidator, showMovieValidator } from '#validators/movie'

/**
 * Controllers only coordinate: validate → call service → respond.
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

  async show({ request }: HttpContext) {
    const { params } = await request.validateUsing(showMovieValidator)
    return { data: await this.movieService.findOrFail(params.id) }
  }
}
