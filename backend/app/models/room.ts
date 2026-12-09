import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column, hasMany } from '@adonisjs/lucid/orm'
import type { BelongsTo, HasMany } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'
import Seat from '#models/seat'
import Showtime from '#models/showtime'

export const ROOM_FORMATS = ['2D', '3D', 'IMAX'] as const
export type RoomFormat = (typeof ROOM_FORMATS)[number]

/** Requirement 13: a room (sala) of a cinema. */
export default class Room extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column({ serializeAs: null })
  declare cinemaId: number

  @column()
  declare name: string

  @column()
  declare format: RoomFormat

  @belongsTo(() => Cinema)
  declare cinema: BelongsTo<typeof Cinema>

  @hasMany(() => Seat)
  declare seats: HasMany<typeof Seat>

  @hasMany(() => Showtime)
  declare showtimes: HasMany<typeof Showtime>

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null

  serializeExtras() {
    const extras: Record<string, unknown> = {}
    for (const [key, out] of [
      ['seats_count', 'seatsCount'],
      ['vip_count', 'vipSeats'],
      ['accessible_count', 'accessibleSeats'],
    ] as const) {
      if (this.$extras[key] !== undefined) extras[out] = Number(this.$extras[key])
    }
    return extras
  }
}
