import vine from '@vinejs/vine'
import { existsIn } from '#validators/helpers'

/**
 * POST /api/v1/favorites { movieId }
 */
export const createFavoriteValidator = vine.compile(
  vine.object({
    movieId: vine.number().withoutDecimals().positive().exists(existsIn('movies')),
  })
)

/**
 * DELETE /api/v1/favorites/:movieId
 */
export const favoriteParamsValidator = vine.compile(
  vine.object({
    params: vine.object({
      movieId: vine.number().withoutDecimals().positive(),
    }),
  })
)
