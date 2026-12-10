import Review from '#models/review'

export interface ReviewFilters {
  movieId?: number
  userId?: number
}

/**
 * Reviews with their author and movie (only public columns: never the email).
 */
export default class ReviewQuery {
  static withRelations() {
    return Review.query()
      .preload('user', (u) => u.select('id', 'full_name', 'avatar_url'))
      .preload('movie', (m) => m.select('id', 'title', 'slug', 'poster_url'))
  }

  static filtered(filters: ReviewFilters) {
    const query = this.withRelations()
    if (filters.movieId) query.where('movie_id', filters.movieId)
    if (filters.userId) query.where('user_id', filters.userId)
    return query.orderBy('created_at', 'desc').orderBy('id', 'desc')
  }

  /** Requirement 17 (admin): moderation list, with the author's email. */
  static admin(filters: ReviewFilters & { q?: string; rating?: number }) {
    const query = Review.query()
      .preload('user', (u) => u.select('id', 'full_name', 'avatar_url', 'email'))
      .preload('movie', (m) => m.select('id', 'title', 'slug', 'poster_url'))
    if (filters.movieId) query.where('movie_id', filters.movieId)
    if (filters.rating) query.where('rating', filters.rating)
    if (filters.q) query.whereILike('comment', `%${filters.q}%`)
    return query.orderBy('created_at', 'desc').orderBy('id', 'desc')
  }

  static byId(id: number) {
    return this.withRelations().where('id', id)
  }
}
