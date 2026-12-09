import { Exception } from '@adonisjs/core/exceptions'
import db from '@adonisjs/lucid/services/db'
import ConflictException from '#exceptions/conflict_exception'
import Movie from '#models/movie'
import type User from '#models/user'

export default class FavoriteService {
  /** The user's favorite movies, most recently added first. */
  async list(user: User) {
    return user
      .related('favoriteMovies')
      .query()
      .preload('genres', (g) => g.orderBy('name'))
      .orderBy('favorites.created_at', 'desc')
      .orderBy('movies.id', 'desc')
  }

  async add(user: User, movieId: number) {
    const existing = await db
      .from('favorites')
      .where({ user_id: user.id, movie_id: movieId })
      .first()
    if (existing) {
      throw new ConflictException('Esta película ya está en tus favoritos')
    }
    // A concurrent duplicate still fails on the composite PK → ER_DUP_ENTRY → 409.
    await user.related('favoriteMovies').attach([movieId])
    return Movie.query()
      .where('id', movieId)
      .preload('genres', (g) => g.orderBy('name'))
      .firstOrFail()
  }

  async remove(user: User, movieId: number) {
    const deleted = await db
      .from('favorites')
      .where({ user_id: user.id, movie_id: movieId })
      .delete()
    if (Number(deleted) === 0) {
      throw new Exception('Esta película no está en tus favoritos', { status: 404 })
    }
  }
}
