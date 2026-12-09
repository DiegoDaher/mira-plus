import vine from '@vinejs/vine'
import { RATING_MAX, RATING_MIN } from '#models/review'
import { existsIn } from '#validators/helpers'

const rating = () => vine.number().withoutDecimals().range([RATING_MIN, RATING_MAX])
const comment = () => vine.string().trim().minLength(3).maxLength(1000)
const id = () => vine.number().withoutDecimals().positive()

/**
 * GET /api/v1/reviews?movieId=&userId=&page=&perPage=
 */
export const listReviewsValidator = vine.compile(
  vine.object({
    movieId: id().optional(),
    userId: id().optional(),
    page: vine.number().withoutDecimals().min(1).optional(),
    perPage: vine.number().withoutDecimals().range([1, 50]).optional(),
  })
)

/**
 * POST /api/v1/reviews { movieId, rating, comment }
 */
export const createReviewValidator = vine.compile(
  vine.object({
    movieId: id().exists(existsIn('movies')),
    rating: rating(),
    comment: comment(),
  })
)

/**
 * PATCH /api/v1/reviews/:id { rating?, comment? }
 */
export const updateReviewValidator = vine.compile(
  vine.object({
    rating: rating().optional(),
    comment: comment().optional(),
    params: vine.object({ id: id() }),
  })
)

/**
 * DELETE /api/v1/reviews/:id
 */
export const reviewIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: id() }),
  })
)
