import { DateTime } from 'luxon'
import { BaseModel, column, manyToMany } from '@adonisjs/lucid/orm'
import type { ManyToMany } from '@adonisjs/lucid/types/relations'
import Genre from '#models/genre'

export default class Movie extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare title: string

  @column()
  declare slug: string

  @column()
  declare synopsis: string

  @column()
  declare year: number

  @column()
  declare durationMin: number

  @column()
  declare classification: string | null

  @column({ consume: (value) => (value === null ? null : Number(value)) })
  declare rating: number | null

  @column()
  declare posterUrl: string | null

  @column()
  declare backdropUrl: string | null

  /** YouTube link stored in our DB; the app only opens it. */
  @column()
  declare trailerUrl: string | null

  @column.date()
  declare releaseDate: DateTime | null

  @column({ consume: (value) => Boolean(value) })
  declare isUpcoming: boolean

  @manyToMany(() => Genre, { pivotTable: 'movie_genres' })
  declare genres: ManyToMany<typeof Genre>

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null
}
