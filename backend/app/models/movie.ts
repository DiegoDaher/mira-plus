import { DateTime } from 'luxon'
import { BaseModel, column, manyToMany } from '@adonisjs/lucid/orm'
import type { ManyToMany } from '@adonisjs/lucid/types/relations'
import Genre from '#models/genre'
import User from '#models/user'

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

  /** Users that saved this movie (pivot `favorites`); used for `sort=popular`. */
  @manyToMany(() => User, { pivotTable: 'favorites' })
  declare favoritedBy: ManyToMany<typeof User>

  /**
   * Only the extras we compute on purpose: the favorites count (sort=popular)
   * and the date it was saved (GET /favorites).
   */
  serializeExtras() {
    const extras: Record<string, unknown> = {}
    if (this.$extras.favorites_count !== undefined) {
      extras.favoritesCount = Number(this.$extras.favorites_count)
    }
    if (this.$extras.pivot_created_at !== undefined) {
      extras.favoritedAt = new Date(this.$extras.pivot_created_at).toISOString()
    }
    return extras
  }

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null
}
