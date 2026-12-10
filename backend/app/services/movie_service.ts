import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import type { Classification } from '#models/user_preference'
import MovieQuery, { type MovieFilters } from '#queries/movie_query'
import { assertNoActiveReservations, uniqueSlug } from '#services/helpers'

export type MovieInput = {
  title: string
  synopsis: string
  year: number
  durationMin: number
  classification?: Classification | null
  rating?: number | null
  posterUrl?: string | null
  backdropUrl?: string | null
  trailerUrl?: string | null
  releaseDate?: Date | null
  isUpcoming?: boolean
  genreIds?: number[]
}

export default class MovieService {
  async list(filters: MovieFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 20, ...rest } = filters
    return MovieQuery.filtered(rest).paginate(page, perPage)
  }

  async findOrFail(id: number) {
    return MovieQuery.byId(id).firstOrFail()
  }

  /** Requirement 17 (admin): the slug comes from the title and never changes afterwards. */
  async create(input: MovieInput) {
    const { genreIds = [], ...fields } = input
    const id = await db.transaction(async (trx) => {
      const movie = new Movie().useTransaction(trx)
      movie.merge({ isUpcoming: false, ...this.toColumns(fields) })
      movie.slug = await uniqueSlug('movies', fields.title, {
        fallback: 'pelicula',
        maxLength: 160,
        trx,
      })
      await movie.save()
      await movie.related('genres').sync(genreIds, true, trx)
      return movie.id
    })
    return this.findOrFail(id)
  }

  async update(id: number, input: Partial<MovieInput>) {
    const { genreIds, ...fields } = input
    await db.transaction(async (trx) => {
      const movie = await Movie.findOrFail(id, { client: trx })
      movie.merge(this.toColumns(fields))
      await movie.save()
      if (genreIds) await movie.related('genres').sync(genreIds, true, trx)
    })
    return this.findOrFail(id)
  }

  /** 409 while it has confirmed reservations for upcoming showtimes; otherwise cascades. */
  async delete(id: number) {
    const movie = await Movie.findOrFail(id)
    await assertNoActiveReservations({ movieId: id }, `«${movie.title}»`)
    await movie.delete()
  }

  private toColumns(fields: Partial<Omit<MovieInput, 'genreIds'>>) {
    const { releaseDate, ...rest } = fields
    return {
      ...rest,
      ...(releaseDate !== undefined && {
        releaseDate: releaseDate ? DateTime.fromJSDate(releaseDate, { zone: 'utc' }) : null,
      }),
    }
  }
}
