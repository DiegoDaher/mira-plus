import { DateTime } from 'luxon'
import Movie from '#models/movie'

export interface MovieFilters {
  q?: string
  genre?: string
  year?: number
  upcoming?: boolean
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

    return query.orderBy('release_date', 'desc').orderBy('id', 'desc')
  }

  static byId(id: number) {
    return Movie.query()
      .where('id', id)
      .preload('genres', (g) => g.orderBy('name'))
  }
}
