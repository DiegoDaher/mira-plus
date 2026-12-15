import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Showtime from '#models/showtime'
import User from '#models/user'

export const RESERVATION_STATUSES = ['confirmed', 'cancelled'] as const
export type ReservationStatus = (typeof RESERVATION_STATUSES)[number]

/** Most seats a single reservation can hold. */
export const MAX_SEATS_PER_RESERVATION = 8

/** Requirement 15: a simulated booking of one or more seats in a showtime. */
export default class Reservation extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column({ serializeAs: null })
  declare userId: number

  @column()
  declare showtimeId: number

  /** Ticket code shown to the user, e.g. "MP-7F3K2". */
  @column()
  declare code: string

  @column()
  declare status: ReservationStatus

  @column({ consume: (value) => Number(value) })
  declare total: number

  /** Stored as "F7, F8"; served as ["F7", "F8"]. */
  @column({ serializeAs: 'seats', serialize: (value: string) => value.split(', ') })
  declare seatLabels: string

  @column.dateTime()
  declare cancelledAt: DateTime | null

  /** PLUS: when the ticket was validated at the door (once). */
  @column.dateTime()
  declare checkedInAt: DateTime | null

  /** PLUS: the admin who validated it. */
  @column({ serializeAs: null })
  declare checkedInBy: number | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null

  @belongsTo(() => User)
  declare user: BelongsTo<typeof User>

  @belongsTo(() => Showtime)
  declare showtime: BelongsTo<typeof Showtime>
}
