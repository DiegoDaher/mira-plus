import { Exception } from '@adonisjs/core/exceptions'
import ConflictException from '#exceptions/conflict_exception'
import Review from '#models/review'
import type User from '#models/user'
import ReviewQuery, { type ReviewFilters } from '#queries/review_query'

export default class ReviewService {
  async list(filters: ReviewFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 20, ...rest } = filters
    return ReviewQuery.filtered(rest).paginate(page, perPage)
  }

  /** Requirement 17 (admin): moderation list (deleting uses `delete`). */
  async adminList(
    filters: ReviewFilters & { q?: string; rating?: number; page?: number; perPage?: number }
  ) {
    const { page = 1, perPage = 30, ...rest } = filters
    return ReviewQuery.admin(rest).paginate(page, perPage)
  }

  async create(user: User, data: { movieId: number; rating: number; comment: string }) {
    const existing = await Review.query().where({ userId: user.id, movieId: data.movieId }).first()
    if (existing) {
      throw new ConflictException(
        'Ya publicaste una reseña de esta película; puedes editarla o borrarla'
      )
    }
    // A concurrent duplicate still fails on the unique index → ER_DUP_ENTRY → 409.
    const review = await Review.create({ ...data, userId: user.id })
    return ReviewQuery.byId(review.id).firstOrFail()
  }

  /** Only the author can edit. */
  async update(user: User, id: number, data: { rating?: number; comment?: string }) {
    const review = await Review.findOrFail(id)
    if (review.userId !== user.id) {
      throw new Exception('Solo puedes editar tus propias reseñas', { status: 403 })
    }
    await review.merge(data).save()
    return ReviewQuery.byId(review.id).firstOrFail()
  }

  /** The author, or an admin moderating. */
  async delete(user: User, id: number) {
    const review = await Review.findOrFail(id)
    if (review.userId !== user.id && user.role !== 'admin') {
      throw new Exception('Solo puedes borrar tus propias reseñas', { status: 403 })
    }
    await review.delete()
  }
}
