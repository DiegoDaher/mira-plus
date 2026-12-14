import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column, computed } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Movie from '#models/movie'
import Room from '#models/room'

export const SHOWTIME_LANGUAGES = ['dub', 'sub'] as const
export type ShowtimeLanguage = (typeof SHOWTIME_LANGUAGES)[number]

/** Local zone of our cinemas: "a day" of showtimes is a day here. */
export const CINEMA_ZONE = 'America/Mexico_City'

/** Requirement 14: a screening of a movie in a room at a given time. */
export default class Showtime extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare movieId: number

  @column()
  declare roomId: number

  @column.dateTime()
  declare startsAt: DateTime

  @column({ consume: (value) => Number(value) })
  declare price: number

  @column()
  declare language: ShowtimeLanguage

  @belongsTo(() => Movie)
  declare movie: BelongsTo<typeof Movie>

  @belongsTo(() => Room)
  declare room: BelongsTo<typeof Room>

  @column.dateTime({ autoCreate: true, serializeAs: null })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true, serializeAs: null })
  declare updatedAt: DateTime | null

  /** Approximate end, when the movie (and its duration) is loaded. */
  @computed()
  get endsAt() {
    const minutes = this.movie?.durationMin
    return minutes ? this.startsAt.plus({ minutes }).toISO() : null
  }

  serializeExtras() {
    const extras: Record<string, unknown> = {}
    if (this.$extras.seats_total !== undefined) {
      extras.seatsTotal = Number(this.$extras.seats_total)
    }
    if (this.$extras.seats_available !== undefined) {
      extras.seatsAvailable = Number(this.$extras.seats_available)
    }
    if (this.$extras.reservations_count !== undefined) {
      extras.reservationsCount = Number(this.$extras.reservations_count)
    }
    // PLUS: attendance of the access control (GET /admin/tickets/attendance).
    if (this.$extras.checked_in_count !== undefined) {
      extras.checkedInCount = Number(this.$extras.checked_in_count)
    }
    if (this.$extras.seats_sold !== undefined) {
      extras.seatsSold = Number(this.$extras.seats_sold)
    }
    if (this.$extras.seats_checked_in !== undefined) {
      extras.seatsCheckedIn = Number(this.$extras.seats_checked_in)
    }
    return extras
  }
}
