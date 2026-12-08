import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column, manyToMany } from '@adonisjs/lucid/orm'
import type { BelongsTo, ManyToMany } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'
import Movie from '#models/movie'

export const EVENT_TYPES = ['festival', 'premiere', 'marathon', 'special_screening'] as const
export type EventType = (typeof EVENT_TYPES)[number]

export default class Event extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare cinemaId: number

  @column()
  declare title: string

  @column()
  declare slug: string

  @column()
  declare type: EventType

  @column()
  declare description: string

  @column()
  declare posterUrl: string | null

  @column.dateTime()
  declare startsAt: DateTime

  @column.dateTime()
  declare endsAt: DateTime | null

  @column({ consume: (value) => (value === null ? null : Number(value)) })
  declare price: number | null

  @column()
  declare capacity: number | null

  /** Adds `moviesCount` when the query used withCount('movies'). */
  serializeExtras() {
    const count = this.$extras.movies_count
    return count === undefined ? {} : { moviesCount: Number(count) }
  }

  @belongsTo(() => Cinema)
  declare cinema: BelongsTo<typeof Cinema>

  @manyToMany(() => Movie, { pivotTable: 'event_movies', pivotColumns: ['position'] })
  declare movies: ManyToMany<typeof Movie>

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null
}
