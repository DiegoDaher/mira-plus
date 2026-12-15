import { BaseSeeder } from '@adonisjs/lucid/seeders'
import Movie from '#models/movie'
import Review from '#models/review'
import User from '#models/user'

/**
 * A few community reviews so /resenas and the movie detail are not empty.
 * Idempotent: one review per (user, movie), updated in place.
 */
const REVIEWS = [
  {
    email: 'user@miraplus.test',
    slug: 'coco',
    rating: 5,
    comment: 'La vi con mi familia y terminamos llorando todos. La música es preciosa.',
  },
  {
    email: 'user@miraplus.test',
    slug: 'dune-part-two',
    rating: 4,
    comment: 'Visualmente impresionante; el sonido en sala grande vale cada peso.',
  },
  {
    email: 'user@miraplus.test',
    slug: 'inside-out-2',
    rating: 4,
    comment: 'Ansiedad está perfectamente retratada. Muy buena secuela.',
  },
  {
    email: 'admin@miraplus.test',
    slug: 'coco',
    rating: 4,
    comment: 'Un clásico moderno para Día de Muertos.',
  },
  {
    email: 'admin@miraplus.test',
    slug: 'interstellar',
    rating: 5,
    comment: 'Cada reestreno la disfruto más. La escena del muelle sigue doliendo.',
  },
  {
    email: 'admin@miraplus.test',
    slug: 'spider-man-into-the-spider-verse',
    rating: 5,
    comment: 'La animación más creativa de la década.',
  },
]

export default class extends BaseSeeder {
  async run() {
    for (const { email, slug, rating, comment } of REVIEWS) {
      const user = await User.findByOrFail('email', email)
      const movie = await Movie.findByOrFail('slug', slug)
      await Review.updateOrCreate({ userId: user.id, movieId: movie.id }, { rating, comment })
    }
  }
}
