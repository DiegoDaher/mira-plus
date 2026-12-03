import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Genre from '#models/genre'

/**
 * Sample catalogue for class use. Poster URLs are static image links stored
 * in OUR database; the app never calls a third-party movie API.
 */
const poster = (path: string) => `https://image.tmdb.org/t/p/w500/${path}.jpg`

const MOVIES = [
  {
    title: 'Wish',
    slug: 'wish',
    synopsis: 'Asha y una estrella unen fuerzas para ayudar a su comunidad en el reino de Rosas.',
    year: 2023,
    durationMin: 95,
    classification: 'A',
    rating: 6.5,
    posterUrl: poster('AcoVfiv1rrWOmAdpnAMnM56ki19'),
    releaseDate: '2023-11-22',
    isUpcoming: false,
    genres: ['animacion', 'fantasia', 'familiar'],
  },
  {
    title: 'Coco',
    slug: 'coco',
    synopsis:
      'Miguel sueña con ser músico y termina en la Tierra de los Muertos buscando a su tatarabuelo.',
    year: 2017,
    durationMin: 105,
    classification: 'A',
    rating: 8.4,
    posterUrl: poster('gGEsBPAijhVUFoiNpgZXqRVWJt2'),
    releaseDate: '2017-10-27',
    isUpcoming: false,
    genres: ['animacion', 'familiar', 'fantasia'],
  },
  {
    title: 'Soul',
    slug: 'soul',
    synopsis:
      'Un maestro de música que sueña con el jazz descubre qué significa realmente tener alma.',
    year: 2020,
    durationMin: 100,
    classification: 'A',
    rating: 8.0,
    posterUrl: poster('hm58Jw4Lw8OIeECIq5qyPYhAeRJ'),
    releaseDate: '2020-12-25',
    isUpcoming: false,
    genres: ['animacion', 'fantasia', 'familiar'],
  },
  {
    title: 'Spider-Man: Into the Spider-Verse',
    slug: 'spider-man-into-the-spider-verse',
    synopsis: 'Miles Morales se convierte en Spider-Man y conoce a héroes de otras dimensiones.',
    year: 2018,
    durationMin: 117,
    classification: 'A',
    rating: 8.4,
    posterUrl: poster('iiZZdoQBEYBv6id8su7ImL0oCbD'),
    releaseDate: '2018-12-14',
    isUpcoming: false,
    genres: ['accion', 'animacion', 'ciencia-ficcion'],
  },
  {
    title: 'Inside Out 2',
    slug: 'inside-out-2',
    synopsis: 'Riley entra a la adolescencia y nuevas emociones llegan al cuartel general.',
    year: 2024,
    durationMin: 96,
    classification: 'A',
    rating: 7.6,
    posterUrl: poster('vpnVM9B6NMmQpWeZvzLvDESb2QY'),
    releaseDate: '2024-06-14',
    isUpcoming: false,
    genres: ['animacion', 'familiar', 'drama'],
  },
  {
    title: 'Dune: Part Two',
    slug: 'dune-part-two',
    synopsis: 'Paul Atreides se une a los Fremen y emprende un camino de venganza en Arrakis.',
    year: 2024,
    durationMin: 166,
    classification: 'B',
    rating: 8.5,
    posterUrl: poster('1pdfLvkbY9ohJlCjQH2CZjjYVvJ'),
    releaseDate: '2024-03-01',
    isUpcoming: false,
    genres: ['ciencia-ficcion', 'accion', 'drama'],
  },
  {
    title: 'Oppenheimer',
    slug: 'oppenheimer',
    synopsis: 'La historia del físico J. Robert Oppenheimer y el desarrollo de la bomba atómica.',
    year: 2023,
    durationMin: 180,
    classification: 'B15',
    rating: 8.3,
    posterUrl: poster('8Gxv8gSFCU0XGDykEGv7zR1n2ua'),
    releaseDate: '2023-07-21',
    isUpcoming: false,
    genres: ['drama'],
  },
  {
    title: 'Interstellar',
    slug: 'interstellar',
    synopsis:
      'Reestreno especial: un grupo de exploradores viaja a través de un agujero de gusano para salvar a la humanidad.',
    year: 2014,
    durationMin: 169,
    classification: 'B',
    rating: 8.7,
    posterUrl: poster('gEU2QniE6E77NI6lCU6MxlNBvIx'),
    releaseDate: '2027-01-15',
    isUpcoming: true,
    genres: ['ciencia-ficcion', 'drama'],
  },
]

export default class extends BaseSeeder {
  async run() {
    const genres = await Genre.all()
    const genreIdBySlug = new Map(genres.map((g) => [g.slug, g.id]))

    for (const { genres: genreSlugs, releaseDate, ...data } of MOVIES) {
      const movie = await Movie.updateOrCreate(
        { slug: data.slug },
        { ...data, releaseDate: DateTime.fromISO(releaseDate) }
      )
      const ids = genreSlugs.map((slug) => genreIdBySlug.get(slug)).filter((id) => id !== undefined)
      await movie.related('genres').sync(ids)
    }
  }
}
