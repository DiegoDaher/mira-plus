import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import ReviewService from '#services/review_service'
import {
  createReviewValidator,
  listReviewsValidator,
  reviewIdValidator,
  updateReviewValidator,
} from '#validators/review'

/**
 * GET /reviews is public (community feed); writing needs a token.
 */
@inject()
export default class ReviewsController {
  constructor(private reviewService: ReviewService) {}

  async index({ request }: HttpContext) {
    const filters = await request.validateUsing(listReviewsValidator, { data: request.qs() })
    return this.reviewService.list(filters)
  }

  async store({ auth, request, response }: HttpContext) {
    const data = await request.validateUsing(createReviewValidator)
    const review = await this.reviewService.create(auth.getUserOrFail(), data)
    return response.created({ data: review })
  }

  async update({ auth, request }: HttpContext) {
    const { params, ...data } = await request.validateUsing(updateReviewValidator)
    return { data: await this.reviewService.update(auth.getUserOrFail(), params.id, data) }
  }

  async destroy({ auth, request, response }: HttpContext) {
    const { params } = await request.validateUsing(reviewIdValidator)
    await this.reviewService.delete(auth.getUserOrFail(), params.id)
    return response.noContent()
  }
}
