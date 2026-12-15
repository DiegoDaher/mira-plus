import { DateTime } from 'luxon'
import hash from '@adonisjs/core/services/hash'
import { compose } from '@adonisjs/core/helpers'
import { BaseModel, column, hasMany, hasOne, manyToMany } from '@adonisjs/lucid/orm'
import type { HasMany, HasOne, ManyToMany } from '@adonisjs/lucid/types/relations'
import { withAuthFinder } from '@adonisjs/auth/mixins/lucid'
import { DbAccessTokensProvider } from '@adonisjs/auth/access_tokens'
import Genre from '#models/genre'
import Movie from '#models/movie'
import Reservation from '#models/reservation'
import Review from '#models/review'
import UserPreference from '#models/user_preference'

export type UserRole = 'user' | 'admin'

/**
 * `withAuthFinder` registers a `beforeSave` hook that hashes the
 * password with scrypt whenever it changes, so plain passwords
 * never reach the database.
 */
const AuthFinder = withAuthFinder(() => hash.use('scrypt'), {
  uids: ['email'],
  passwordColumnName: 'password',
})

export default class User extends compose(BaseModel, AuthFinder) {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare fullName: string | null

  @column()
  declare avatarUrl: string | null

  @column()
  declare email: string

  @column({ serializeAs: null })
  declare password: string

  @column()
  declare role: UserRole

  /** Último inicio de sesión (UTC). Null si nunca ha entrado. */
  @column.dateTime()
  declare lastLoginAt: DateTime | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @hasOne(() => UserPreference)
  declare preference: HasOne<typeof UserPreference>

  @manyToMany(() => Genre, { pivotTable: 'user_favorite_genres' })
  declare favoriteGenres: ManyToMany<typeof Genre>

  /** Requirement 10: movies the user saved. */
  @manyToMany(() => Movie, {
    pivotTable: 'favorites',
    pivotTimestamps: { createdAt: 'created_at', updatedAt: false },
  })
  declare favoriteMovies: ManyToMany<typeof Movie>

  @hasMany(() => Reservation)
  declare reservations: HasMany<typeof Reservation>

  @hasMany(() => Review)
  declare reviews: HasMany<typeof Review>

  /** Admin panel (req. 17): confirmed reservations and reviews of each account. */
  serializeExtras() {
    const extras: Record<string, unknown> = {}
    if (this.$extras.reservations_count !== undefined) {
      extras.reservationsCount = Number(this.$extras.reservations_count)
    }
    if (this.$extras.reviews_count !== undefined) {
      extras.reviewsCount = Number(this.$extras.reviews_count)
    }
    return extras
  }

  static accessTokens = DbAccessTokensProvider.forModel(User)
}
