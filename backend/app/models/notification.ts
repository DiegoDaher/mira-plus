import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import User from '#models/user'

/**
 * - release: a new upcoming movie (respects `notifyReleases`).
 * - event: a festival, premiere, marathon or special screening (respects `notifyEvents`).
 * - reservation: reminder of a booked showtime in the next 24 h (always).
 */
export const NOTIFICATION_TYPES = ['release', 'event', 'reservation'] as const
export type NotificationType = (typeof NOTIFICATION_TYPES)[number]

/** Requirement 16: an in-app notice for one user. */
export default class Notification extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column({ serializeAs: null })
  declare userId: number

  @column()
  declare type: NotificationType

  @column()
  declare title: string

  @column()
  declare body: string

  /** Route of the app to open, e.g. "/eventos/3". */
  @column()
  declare link: string | null

  /** The movie, event or reservation it talks about. */
  @column()
  declare refId: number | null

  @column.dateTime()
  declare readAt: DateTime | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @belongsTo(() => User)
  declare user: BelongsTo<typeof User>
}
