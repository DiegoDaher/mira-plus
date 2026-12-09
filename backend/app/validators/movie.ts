import vine from '@vinejs/vine'
import { MOVIE_SORTS } from '#queries/movie_query'

const genre = () =>
  vine
    .string()
    .trim()
    .regex(/^[a-z0-9-]+$/)
    .maxLength(60)
    .optional()

const listFields = {
  genre: genre(),
  year: vine.number().withoutDecimals().range([1900, 2100]).optional(),
  upcoming: vine.boolean().optional(),
  sort: vine.enum(MOVIE_SORTS).optional(),
  page: vine.number().withoutDecimals().min(1).optional(),
  perPage: vine.number().withoutDecimals().range([1, 50]).optional(),
}

/**
 * GET /api/v1/movies?q=&genre=&year=&upcoming=&sort=&page=&perPage=
 */
export const listMoviesValidator = vine.compile(
  vine.object({
    q: vine.string().trim().minLength(1).maxLength(100).optional(),
    ...listFields,
  })
)

/**
 * GET /api/v1/movies/search?q=&genre=&year=&upcoming=&sort=&page=&perPage=
 * Same filters as the list, but the text is required and the default order is relevance.
 */
export const searchMoviesValidator = vine.compile(
  vine.object({
    q: vine.string().trim().minLength(1).maxLength(100),
    ...listFields,
  })
)

/**
 * GET /api/v1/movies/:id
 */
export const showMovieValidator = vine.compile(
  vine.object({
    params: vine.object({
      id: vine.number().withoutDecimals().positive(),
    }),
  })
)
