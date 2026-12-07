import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import Cinema from '#models/cinema'
import Event, { type EventType } from '#models/event'
import Movie from '#models/movie'

/**
 * One event of each type. Dates are relative to the day the seeder runs
 * (local time in Mexico, stored in UTC) so the demo never runs out of events.
 */
const at = (days: number, hour: number, minute = 0) =>
  DateTime.now()
    .setZone('America/Mexico_City')
    .plus({ days })
    .set({ hour, minute, second: 0, millisecond: 0 })
    .toUTC()

type SeedEvent = {
  slug: string
  title: string
  type: EventType
  cinema: string
  description: string
  posterFrom: string
  startsAt: DateTime
  endsAt: DateTime | null
  price: number | null
  capacity: number | null
  movies: string[]
}

const EVENTS: SeedEvent[] = [
  {
    slug: 'premiere-el-viaje-de-chihiro',
    title: 'Premiere: El viaje de Chihiro (reestreno)',
    type: 'premiere',
    cinema: 'mira-centro',
    description:
      'Noche de apertura del reestreno por aniversario, con alfombra roja, charla sobre Studio Ghibli y regalo conmemorativo para los asistentes.',
    posterFrom: 'el-viaje-de-chihiro',
    startsAt: at(2, 20),
    endsAt: at(2, 23),
    price: 180,
    capacity: 220,
    movies: ['el-viaje-de-chihiro'],
  },
  {
    slug: 'maraton-nolan',
    title: 'Maratón Christopher Nolan',
    type: 'marathon',
    cinema: 'mira-paseo',
    description:
      'Tres películas seguidas en la sala más grande: The Dark Knight, Interstellar y Oppenheimer. Incluye combo de palomitas y café entre funciones.',
    posterFrom: 'interstellar',
    startsAt: at(9, 14),
    endsAt: at(9, 23, 30),
    price: 320,
    capacity: 180,
    movies: ['the-dark-knight', 'interstellar', 'oppenheimer'],
  },
  {
    slug: 'festival-de-animacion',
    title: 'Festival de Animación Mira+',
    type: 'festival',
    cinema: 'mira-cineteca',
    description:
      'Cuatro días dedicados a la animación: funciones, conversatorios y talleres para niñas, niños y adultos.',
    posterFrom: 'coco',
    startsAt: at(15, 11),
    endsAt: at(18, 21),
    price: 90,
    capacity: 150,
    movies: ['coco', 'soul', 'spider-man-into-the-spider-verse', 'inside-out-2', 'wish'],
  },
  {
    slug: 'volver-al-futuro-funcion-especial',
    title: 'Volver al futuro: función especial con trivia',
    type: 'special_screening',
    cinema: 'mira-centro',
    description:
      'Función especial con trivia antes de la película, concurso de disfraces de los 80 y premios para los mejores Marty y Doc.',
    posterFrom: 'volver-al-futuro',
    startsAt: at(21, 19, 30),
    endsAt: null,
    price: 120,
    capacity: 120,
    movies: ['volver-al-futuro'],
  },
  {
    slug: 'premiere-toy-story',
    title: 'Premiere familiar: Toy Story',
    type: 'premiere',
    cinema: 'mira-paseo',
    description:
      'Función de estreno del reestreno de Toy Story, con actividades para toda la familia antes de la película.',
    posterFrom: 'toy-story',
    startsAt: at(59, 12),
    endsAt: at(59, 15),
    price: null,
    capacity: 200,
    movies: ['toy-story'],
  },
]

export default class extends BaseSeeder {
  async run() {
    const allCinemas = await Cinema.all()
    const allMovies = await Movie.all()
    const cinemas = new Map(allCinemas.map((c) => [c.slug, c.id]))
    const movies = new Map(allMovies.map((m) => [m.slug, m]))

    for (const { movies: movieSlugs, cinema, posterFrom, ...data } of EVENTS) {
      const event = await Event.updateOrCreate(
        { slug: data.slug },
        {
          ...data,
          cinemaId: cinemas.get(cinema)!,
          posterUrl: movies.get(posterFrom)?.posterUrl ?? null,
        }
      )
      const pivot: Record<number, { position: number }> = {}
      movieSlugs.forEach((slug, index) => {
        const movie = movies.get(slug)
        if (movie) pivot[movie.id] = { position: index + 1 }
      })
      await event.related('movies').sync(pivot)
    }
  }
}
