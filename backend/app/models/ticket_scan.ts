import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Reservation from '#models/reservation'
import User from '#models/user'

/**
 * PLUS · result of validating a ticket at the door.
 * - valid: first entry, the check-in was recorded.
 * - already_used: the ticket had already entered (409).
 * - cancelled / too_early / expired: the reservation cannot enter now (422).
 * - invalid: forged QR or unknown code (422 / 404).
 */
export const SCAN_RESULTS = [
  'valid',
  'already_used',
  'cancelled',
  'too_early',
  'expired',
  'invalid',
] as const
export type ScanResult = (typeof SCAN_RESULTS)[number]

export const SCAN_METHODS = ['qr', 'code'] as const
export type ScanMethod = (typeof SCAN_METHODS)[number]

/** PLUS · access log: every attempt to validate a ticket. */
export default class TicketScan extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare reservationId: number | null

  @column()
  declare scannedBy: number | null

  @column()
  declare result: ScanResult

  @column()
  declare method: ScanMethod

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @belongsTo(() => Reservation)
  declare reservation: BelongsTo<typeof Reservation>

  @belongsTo(() => User, { foreignKey: 'scannedBy' })
  declare scanner: BelongsTo<typeof User>
}
