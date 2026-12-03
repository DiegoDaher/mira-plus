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
    if (filters.upcoming !== undefined) {
      query.where('is_upcoming', filters.upcoming)
    }

    return query.orderBy('release_date', 'desc').orderBy('id', 'desc')
  }

  static byId(id: number) {
    return Movie.query()
      .where('id', id)
      .preload('genres', (g) => g.orderBy('name'))
  }
}
