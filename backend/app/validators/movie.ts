import vine from '@vinejs/vine'
import { CLASSIFICATIONS } from '#models/user_preference'
import { MOVIE_SORTS } from '#queries/movie_query'
import { existsIn } from '#validators/helpers'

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

const url = () =>
  vine
    .string()
    .trim()
    .url({ require_protocol: true, protocols: ['http', 'https'] })
    .maxLength(500)
    .nullable()

const movieFields = {
  title: vine.string().trim().minLength(1).maxLength(150),
  synopsis: vine.string().trim().minLength(10).maxLength(5000),
  year: vine.number().withoutDecimals().range([1900, 2100]),
  durationMin: vine.number().withoutDecimals().range([30, 400]),
  classification: vine.enum(CLASSIFICATIONS).nullable(),
  rating: vine.number().range([0, 10]).decimal([0, 1]).nullable(),
  posterUrl: url(),
  backdropUrl: url(),
  trailerUrl: url(),
  releaseDate: vine.date({ formats: ['YYYY-MM-DD'] }).nullable(),
  isUpcoming: vine.boolean(),
  genreIds: vine
    .array(vine.number().withoutDecimals().positive().exists(existsIn('genres')))
    .maxLength(8)
    .distinct(),
}

/**
 * POST /api/v1/movies (admin). The slug is generated from the title.
 */
export const createMovieValidator = vine.compile(
  vine.object({
    ...movieFields,
    classification: movieFields.classification.optional(),
    rating: movieFields.rating.optional(),
    posterUrl: movieFields.posterUrl.optional(),
    backdropUrl: movieFields.backdropUrl.optional(),
    trailerUrl: movieFields.trailerUrl.optional(),
    releaseDate: movieFields.releaseDate.optional(),
    isUpcoming: movieFields.isUpcoming.optional(),
    genreIds: movieFields.genreIds.optional(),
  })
)

/**
 * PATCH /api/v1/movies/:id (admin). Every field optional.
 */
export const updateMovieValidator = vine.compile(
  vine.object({
    title: movieFields.title.optional(),
    synopsis: movieFields.synopsis.optional(),
    year: movieFields.year.optional(),
    durationMin: movieFields.durationMin.optional(),
    classification: movieFields.classification.optional(),
    rating: movieFields.rating.optional(),
    posterUrl: movieFields.posterUrl.optional(),
    backdropUrl: movieFields.backdropUrl.optional(),
    trailerUrl: movieFields.trailerUrl.optional(),
    releaseDate: movieFields.releaseDate.optional(),
    isUpcoming: movieFields.isUpcoming.optional(),
    genreIds: movieFields.genreIds.optional(),
  })
)
