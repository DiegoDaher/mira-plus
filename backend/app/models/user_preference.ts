import { DateTime } from 'luxon'
import { BaseModel, column } from '@adonisjs/lucid/orm'

export const LANGUAGES = ['es', 'en'] as const
export type Language = (typeof LANGUAGES)[number]

/** Mexican film ratings, the same values stored in movies.classification. */
export const CLASSIFICATIONS = ['AA', 'A', 'B', 'B15', 'C', 'D'] as const
export type Classification = (typeof CLASSIFICATIONS)[number]

export default class UserPreference extends BaseModel {
  @column({ isPrimary: true, serializeAs: null })
  declare userId: number

  @column()
  declare preferredLanguage: Language

  @column()
  declare preferredClassification: Classification | null

  @column({ consume: (value) => Boolean(value) })
  declare notifyReleases: boolean

  @column({ consume: (value) => Boolean(value) })
  declare notifyEvents: boolean

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null
}
