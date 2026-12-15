import { DateTime } from 'luxon'
import { BaseModel, column, hasMany } from '@adonisjs/lucid/orm'
import type { HasMany } from '@adonisjs/lucid/types/relations'
import Event from '#models/event'
import Room from '#models/room'

export default class Cinema extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare name: string

  @column()
  declare slug: string

  @column()
  declare address: string

  @column()
  declare city: string

  @hasMany(() => Event)
  declare events: HasMany<typeof Event>

  @hasMany(() => Room)
  declare rooms: HasMany<typeof Room>

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null

  serializeExtras() {
    return this.$extras.rooms_count === undefined
      ? {}
      : { roomsCount: Number(this.$extras.rooms_count) }
  }
}
