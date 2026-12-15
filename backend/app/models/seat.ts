import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Room from '#models/room'

export const SEAT_TYPES = ['standard', 'vip', 'accessible'] as const
export type SeatType = (typeof SEAT_TYPES)[number]

/** What each seat type adds to the showtime price (MXN). */
export const SEAT_SURCHARGE: Record<SeatType, number> = { standard: 0, vip: 40, accessible: 0 }

export default class Seat extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column({ serializeAs: null })
  declare roomId: number

  @column()
  declare row: string

  @column({ consume: (value) => Number(value) })
  declare number: number

  @column()
  declare type: SeatType

  @belongsTo(() => Room)
  declare room: BelongsTo<typeof Room>

  get label() {
    return `${this.row}${this.number}`
  }
}
