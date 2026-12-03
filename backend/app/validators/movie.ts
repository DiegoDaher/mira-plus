import vine from '@vinejs/vine'

/**
 * GET /api/v1/movies?q=&genre=&year=&upcoming=&page=&perPage=
 */
export const listMoviesValidator = vine.compile(
  vine.object({
    q: vine.string().trim().minLength(1).maxLength(100).optional(),
    genre: vine
      .string()
      .trim()
      .regex(/^[a-z0-9-]+$/)
      .maxLength(60)
      .optional(),
    year: vine.number().withoutDecimals().range([1900, 2100]).optional(),
    upcoming: vine.boolean().optional(),
    page: vine.number().withoutDecimals().min(1).optional(),
    perPage: vine.number().withoutDecimals().range([1, 50]).optional(),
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
