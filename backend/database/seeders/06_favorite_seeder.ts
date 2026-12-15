import { BaseSeeder } from '@adonisjs/lucid/seeders'
import Movie from '#models/movie'
import User from '#models/user'

/**
 * A couple of favorites for the demo user, so /favoritos is not empty on first login.
 * Idempotent: `sync(ids, false)` only adds the missing ones.
 */
export default class extends BaseSeeder {
  async run() {
    const user = await User.findByOrFail('email', 'user@miraplus.test')
    const movies = await Movie.query().whereIn('slug', ['coco', 'dune-part-two'])
    await user.related('favoriteMovies').sync(
      movies.map((m) => m.id),
      false
    )
  }
}
