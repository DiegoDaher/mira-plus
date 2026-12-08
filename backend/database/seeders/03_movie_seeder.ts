import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Genre from '#models/genre'

/**
 * Sample catalogue for class use. Poster URLs are static image links stored
 * in OUR database; the app never calls a third-party movie API.
 */
const poster = (path: string) => `https://image.tmdb.org/t/p/w500/${path}.jpg`
const youtube = (id: string) => `https://www.youtube.com/watch?v=${id}`

/**
 * Upcoming releases are dated relative to the day the seeder runs, so the
 * countdowns always have something to count. Re-run `db:seed` to refresh them.
 */
const inDays = (days: number) => DateTime.now().plus({ days }).toISODate()!

const TRAILERS: Record<string, string> = {
  'coco': youtube('Ga6RYejo6Hk'),
  'spider-man-into-the-spider-verse': youtube('g4Hbz2jLxvQ'),
  'dune-part-two': youtube('U2Qp5pL3ovA'),
  'oppenheimer': youtube('uYPbbksJxIg'),
  'interstellar': youtube('zSWdZVtXT7E'),
  'el-viaje-de-chihiro': youtube('ByXuk9QqQkk'),
  'the-dark-knight': youtube('EXeTwQWrcwY'),
  'volver-al-futuro': youtube('qvsgGtivCgs'),
  'toy-story': youtube('v-PjgYDrg70'),
}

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
    releaseDate: inDays(40),
    isUpcoming: true,
    genres: ['ciencia-ficcion', 'drama'],
  },
  {
    title: 'El viaje de Chihiro',
    slug: 'el-viaje-de-chihiro',
    synopsis:
      'Reestreno por aniversario: Chihiro queda atrapada en un mundo de espíritus y debe trabajar en una casa de baños para salvar a sus padres.',
    year: 2001,
    durationMin: 125,
    classification: 'A',
    rating: 8.5,
    posterUrl: poster('39wmItIWsg5sZMyRUHLkWBcuVCM'),
    releaseDate: inDays(3),
    isUpcoming: true,
    genres: ['animacion', 'fantasia', 'familiar'],
  },
  {
    title: 'The Dark Knight',
    slug: 'the-dark-knight',
    synopsis:
      'Reestreno en formato gran pantalla: Batman enfrenta al Joker, un criminal que quiere sumir a Ciudad Gótica en el caos.',
    year: 2008,
    durationMin: 152,
    classification: 'B',
    rating: 8.5,
    posterUrl: poster('qJ2tW6WMUDux911r6m7haRef0WH'),
    releaseDate: inDays(12),
    isUpcoming: true,
    genres: ['accion', 'drama'],
  },
  {
    title: 'Volver al futuro',
    slug: 'volver-al-futuro',
    synopsis:
      'Reestreno especial: Marty McFly viaja accidentalmente a 1955 y debe lograr que sus padres se enamoren para poder regresar.',
    year: 1985,
    durationMin: 116,
    classification: 'A',
    rating: 8.3,
    posterUrl: poster('fNOH9f1aA7XRTzl1sAOx9iF553Q'),
    releaseDate: inDays(25),
    isUpcoming: true,
    genres: ['ciencia-ficcion', 'familiar'],
  },
  {
    title: 'Toy Story',
    slug: 'toy-story',
    synopsis:
      'Reestreno por aniversario: Woody y Buzz Lightyear pasan de rivales a amigos cuando terminan lejos de Andy.',
    year: 1995,
    durationMin: 81,
    classification: 'AA',
    rating: 8.0,
    posterUrl: poster('uXDfjJbdP4ijW5hWSBrPrlKpxab'),
    releaseDate: inDays(60),
    isUpcoming: true,
    genres: ['animacion', 'familiar'],
  },
]

export default class extends BaseSeeder {
  async run() {
    const genres = await Genre.all()
    const genreIdBySlug = new Map(genres.map((g) => [g.slug, g.id]))

    for (const { genres: genreSlugs, releaseDate, ...data } of MOVIES) {
      const movie = await Movie.updateOrCreate(
        { slug: data.slug },
        {
          ...data,
          releaseDate: DateTime.fromISO(releaseDate),
          trailerUrl: TRAILERS[data.slug] ?? null,
        }
      )
      const ids = genreSlugs.map((slug) => genreIdBySlug.get(slug)).filter((id) => id !== undefined)
      await movie.related('genres').sync(ids)
    }
  }
}
