import { DateTime } from 'luxon'
import { BaseModel, column, manyToMany } from '@adonisjs/lucid/orm'
import type { ManyToMany } from '@adonisjs/lucid/types/relations'
import Movie from '#models/movie'

export default class Genre extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare name: string

  @column()
  declare slug: string

  @manyToMany(() => Movie, { pivotTable: 'movie_genres' })
  declare movies: ManyToMany<typeof Movie>

  /** How many movies use it (admin panel: a genre in use cannot be deleted). */
  serializeExtras() {
    return this.$extras.movies_count === undefined
      ? {}
      : { moviesCount: Number(this.$extras.movies_count) }
  }

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null
}
