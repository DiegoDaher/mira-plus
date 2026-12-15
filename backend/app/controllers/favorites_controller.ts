import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import FavoriteService from '#services/favorite_service'
import { createFavoriteValidator, favoriteParamsValidator } from '#validators/favorite'

/**
 * /favorites — always the authenticated user's list (the `auth` middleware guarantees one).
 */
@inject()
export default class FavoritesController {
  constructor(private favoriteService: FavoriteService) {}

  async index({ auth }: HttpContext) {
    return { data: await this.favoriteService.list(auth.getUserOrFail()) }
  }

  async store({ auth, request, response }: HttpContext) {
    const { movieId } = await request.validateUsing(createFavoriteValidator)
    const movie = await this.favoriteService.add(auth.getUserOrFail(), movieId)
    return response.created({ data: movie })
  }

  async destroy({ auth, request, response }: HttpContext) {
    const { params } = await request.validateUsing(favoriteParamsValidator)
    await this.favoriteService.remove(auth.getUserOrFail(), params.movieId)
    return response.noContent()
  }
}
