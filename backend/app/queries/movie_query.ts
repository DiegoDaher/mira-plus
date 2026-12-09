import { DateTime } from 'luxon'
import Movie from '#models/movie'

/**
 * relevance: titles that start with `q` first (only with `q`) · release: newest first
 * rating: critics' rating (movies.rating) first · popular: most favorited first
 */
export const MOVIE_SORTS = ['relevance', 'release', 'rating', 'popular'] as const
export type MovieSort = (typeof MOVIE_SORTS)[number]

export interface MovieFilters {
  q?: string
  genre?: string
  year?: number
  upcoming?: boolean
  sort?: MovieSort
}

/**
 * Reusable, composable queries for the movies table.
 * Services call these; controllers never build queries directly.
 */
export default class MovieQuery {
  static filtered(filters: MovieFilters) {
    const query = Movie.query().preload('genres', (g) => g.orderBy('name'))

    if (filters.q) {
      query.whereILike('title', `%${filters.q}%`)
    }
    if (filters.genre) {
      const slug = filters.genre
      query.whereHas('genres', (g) => {
        g.where('slug', slug)
      })
    }
    if (filters.year) {
      query.where('year', filters.year)
    }
    if (filters.upcoming === true) {
      // Upcoming = flagged as upcoming AND not released yet, soonest first.
      return query
        .where('is_upcoming', true)
        .where('release_date', '>=', DateTime.now().toISODate()!)
        .orderBy('release_date', 'asc')
        .orderBy('id', 'asc')
    }
    if (filters.upcoming === false) {
      query.where('is_upcoming', false)
    }

    switch (filters.sort) {
      case 'relevance':
        if (filters.q) {
          // Prefix matches ("Spi…" → Spider-Verse) before matches in the middle of the title.
          query.orderByRaw('CASE WHEN title LIKE ? THEN 0 ELSE 1 END', [`${filters.q}%`])
        }
        break
      case 'rating':
        query.orderByRaw('rating IS NULL').orderBy('rating', 'desc')
        break
      case 'popular':
        query
          .withCount('favoritedBy', (f) => f.as('favorites_count'))
          .orderBy('favorites_count', 'desc')
        break
    }

    return query.orderBy('release_date', 'desc').orderBy('id', 'desc')
  }

  /** Detail: genres plus the community score (reviewsCount, reviewsAvg). */
  static byId(id: number) {
    return Movie.query()
      .where('id', id)
      .preload('genres', (g) => g.orderBy('name'))
      .withCount('reviews', (r) => r.as('reviews_count'))
      .withAggregate('reviews', (r) => r.avg('rating').as('reviews_avg'))
  }
}
