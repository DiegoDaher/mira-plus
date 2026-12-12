import { createHmac, timingSafeEqual } from 'node:crypto'
import { Exception } from '@adonisjs/core/exceptions'
import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { DateTime } from 'luxon'
import { appKey } from '#config/app'
import ConflictException from '#exceptions/conflict_exception'
import Reservation from '#models/reservation'
import Showtime, { CINEMA_ZONE } from '#models/showtime'
import TicketScan, { type ScanMethod, type ScanResult } from '#models/ticket_scan'
import type User from '#models/user'
import ReservationQuery from '#queries/reservation_query'
import { fieldError } from '#services/helpers'

/**
 * PLUS · boleto digital con QR.
 *
 * The QR carries `MP1.<reservationId>.<code>.<signature>`. The signature is an
 * HMAC-SHA256 (APP_KEY) of the reservation id, code, owner and showtime, so a QR
 * cannot be invented or edited: changing any character breaks it. The QR holds no
 * personal data; whoever scans it asks the API, which is the only source of truth.
 *
 * Doors open CHECKIN_OPENS_MIN minutes before the showtime and close when the movie ends.
 * A ticket enters once: the check-in locks the reservation row (FOR UPDATE), so two
 * scanners validating the same QR at the same time get one 200 and one 409.
 */
export const QR_VERSION = 'MP1'
export const CHECKIN_OPENS_MIN = 120
/** Used when the movie has no duration. */
const FALLBACK_DURATION_MIN = 120

const TOKEN_PATTERN = /^MP1\.(\d{1,10})\.(MP-[A-Z0-9]{5})\.([A-Za-z0-9_-]{43})$/

export interface TicketInput {
  token?: string
  code?: string
}

export interface ScanFilters {
  showtimeId?: number
  result?: ScanResult
  /** Local day (YYYY-MM-DD) of the scan. */
  date?: string
  page?: number
  perPage?: number
}

const RESULT_MESSAGES: Record<ScanResult, string> = {
  valid: 'Entrada registrada. ¡Disfruta la función!',
  already_used: 'Este boleto ya se usó',
  cancelled: 'La reserva fue cancelada; el boleto no es válido',
  too_early: 'Todavía no abre el acceso para esta función',
  expired: 'La función ya terminó; el boleto venció',
  invalid: 'El QR no es un boleto válido de Mira+',
}

type Resolved =
  | { kind: 'found'; reservation: Reservation; showtime: Showtime }
  | { kind: 'forged' }
  | { kind: 'unknown_code' }

const sql = (d: DateTime) => d.toUTC().toSQL({ includeOffset: false })!

export default class TicketQrService {
  /** `MP1.<id>.<code>.<hmac>`: what the QR encodes. */
  static sign(reservation: Pick<Reservation, 'id' | 'code' | 'userId' | 'showtimeId'>) {
    const payload = [
      QR_VERSION,
      reservation.id,
      reservation.code,
      reservation.userId,
      reservation.showtimeId,
    ]
    const signature = createHmac('sha256', appKey.release())
      .update(payload.join('|'))
      .digest('base64url')
    return `${QR_VERSION}.${reservation.id}.${reservation.code}.${signature}`
  }

  /** Constant-time comparison of the QR against the one the server would sign. */
  static matches(token: string, reservation: Reservation) {
    const expected = Buffer.from(this.sign(reservation))
    const given = Buffer.from(token)
    return expected.length === given.length && timingSafeEqual(expected, given)
  }

  /** From CHECKIN_OPENS_MIN before the start to the end of the movie. */
  static window(showtime: Showtime) {
    const minutes = showtime.movie?.durationMin || FALLBACK_DURATION_MIN
    return {
      validFrom: showtime.startsAt.minus({ minutes: CHECKIN_OPENS_MIN }),
      validUntil: showtime.startsAt.plus({ minutes }),
    }
  }

  static classify(reservation: Reservation, showtime: Showtime, now = DateTime.now()): ScanResult {
    if (reservation.status === 'cancelled') return 'cancelled'
    if (reservation.checkedInAt) return 'already_used'
    const { validFrom, validUntil } = this.window(showtime)
    if (now < validFrom) return 'too_early'
    if (now > validUntil) return 'expired'
    return 'valid'
  }

  /**
   * GET /reservations/:id/ticket: only the owner gets the QR of their reservation.
   */
  async ticketFor(user: User, id: number) {
    const reservation = await ReservationQuery.byId(id).firstOrFail()
    if (reservation.userId !== user.id) {
      throw new Exception('Este boleto no es tuyo', { status: 403 })
    }
    if (reservation.status === 'cancelled') {
      throw new Exception('Esta reserva está cancelada; su boleto ya no es válido', {
        status: 422,
      })
    }
    return this.serializeTicket(reservation)
  }

  /**
   * GET /reservations/me/tickets: every ticket that can still be used (not cancelled and
   * the movie has not ended), soonest first. The app keeps them to show them offline.
   */
  async walletFor(user: User) {
    const since = DateTime.now().minus({ hours: 6 })
    const reservations = await ReservationQuery.withRelations()
      .select('reservations.*')
      .join('showtimes', 'showtimes.id', 'reservations.showtime_id')
      .where('reservations.user_id', user.id)
      .where('reservations.status', 'confirmed')
      .where('showtimes.starts_at', '>=', sql(since))
      .orderBy('showtimes.starts_at', 'asc')
    const now = DateTime.now()
    return reservations
      .filter((r) => TicketQrService.window(r.showtime).validUntil > now)
      .map((r) => this.serializeTicket(r))
  }

  /**
   * POST /admin/tickets/verify: preview of what the check-in would answer.
   * Records nothing and changes nothing.
   */
  async verify(input: TicketInput) {
    const resolved = await this.resolve(input)
    const { reservation, showtime } = this.assertFound(resolved, input)
    const result = TicketQrService.classify(reservation, showtime)
    return this.outcome(result, reservation.id)
  }

  /**
   * POST /admin/tickets/check-in: validates the ticket and records the entry.
   * Every attempt (valid or not) goes to ticket_scans before answering.
   * 200 valid · 409 already used · 422 forged, cancelled, too early or expired · 404 unknown code.
   */
  async checkIn(admin: User, input: TicketInput) {
    const method: ScanMethod = input.token ? 'qr' : 'code'
    const { result, reservationId, resolved } = await db.transaction(async (trx) => {
      const found = await this.resolve(input, trx)
      let scanResult: ScanResult = 'invalid'
      let id: number | null = null
      if (found.kind === 'found') {
        id = found.reservation.id
        scanResult = TicketQrService.classify(found.reservation, found.showtime)
        if (scanResult === 'valid') {
          found.reservation.useTransaction(trx)
          await found.reservation
            .merge({ checkedInAt: DateTime.now().set({ millisecond: 0 }), checkedInBy: admin.id })
            .save()
        }
      }
      await TicketScan.create(
        { reservationId: id, scannedBy: admin.id, result: scanResult, method },
        { client: trx }
      )
      return { result: scanResult, reservationId: id, resolved: found }
    })

    this.assertFound(resolved, input)
    const outcome = await this.outcome(result, reservationId!)
    if (result === 'valid') return outcome

    const field = method === 'qr' ? 'token' : 'code'
    if (result === 'already_used') {
      const { checkedInAt, checkedInByName } = outcome
      const at = checkedInAt?.setZone(CINEMA_ZONE).toFormat('HH:mm')
      throw new ConflictException(`${RESULT_MESSAGES.already_used}: entró a las ${at}`, [
        {
          field,
          rule: 'already_used',
          message: RESULT_MESSAGES.already_used,
          meta: { checkedInAt: checkedInAt?.toISO(), checkedInBy: checkedInByName },
        },
      ])
    }
    throw fieldError(field, result, RESULT_MESSAGES[result])
  }

  /** GET /admin/ticket-scans: the access log, newest first. */
  async scans(filters: ScanFilters) {
    const { page = 1, perPage = 30, showtimeId, result, date } = filters
    const query = TicketScan.query()
      .preload('scanner', (u) => u.select('id', 'full_name'))
      .preload('reservation', (r) =>
        r
          .preload('user', (u) => u.select('id', 'full_name'))
          .preload('showtime', (s) =>
            s
              .preload('movie', (m) => m.select('id', 'title', 'poster_url', 'duration_min'))
              .preload('room', (room) => room.preload('cinema'))
          )
      )
    if (showtimeId) {
      query.whereHas('reservation', (r) => r.where('showtime_id', showtimeId))
    }
    if (result) query.where('result', result)
    if (date) {
      const day = DateTime.fromISO(date, { zone: CINEMA_ZONE })
      query
        .where('created_at', '>=', sql(day.startOf('day')))
        .where('created_at', '<', sql(day.plus({ days: 1 }).startOf('day')))
    }
    return query.orderBy('created_at', 'desc').orderBy('id', 'desc').paginate(page, perPage)
  }

  /**
   * GET /admin/tickets/attendance?date=: showtimes of a local day that have bookings,
   * with how many reservations and seats were sold and how many already entered.
   */
  async attendance(date?: string) {
    const day = date
      ? DateTime.fromISO(date, { zone: CINEMA_ZONE })
      : DateTime.now().setZone(CINEMA_ZONE).startOf('day')
    const confirmed = `r.showtime_id = showtimes.id and r.status = 'confirmed'`
    return Showtime.query()
      .select('showtimes.*')
      .select(
        db.raw(`(select count(*) from reservations r where ${confirmed}) as reservations_count`)
      )
      .select(
        db.raw(
          `(select count(*) from reservations r where ${confirmed} and r.checked_in_at is not null) as checked_in_count`
        )
      )
      .select(
        db.raw(
          '(select count(*) from reservation_seats rs where rs.showtime_id = showtimes.id) as seats_sold'
        )
      )
      .select(
        db.raw(
          `(select count(*) from reservation_seats rs join reservations r on r.id = rs.reservation_id
            where rs.showtime_id = showtimes.id and r.checked_in_at is not null) as seats_checked_in`
        )
      )
      .whereRaw(`exists (select 1 from reservations r where ${confirmed})`)
      .where('starts_at', '>=', sql(day.startOf('day')))
      .where('starts_at', '<', sql(day.plus({ days: 1 }).startOf('day')))
      .preload('movie', (m) => m.select('id', 'title', 'poster_url', 'duration_min'))
      .preload('room', (r) => r.preload('cinema'))
      .orderBy('starts_at', 'asc')
  }

  private serializeTicket(reservation: Reservation) {
    const { validFrom, validUntil } = TicketQrService.window(reservation.showtime)
    return {
      ...reservation.serialize(),
      ticket: {
        qrToken: TicketQrService.sign(reservation),
        validFrom: validFrom.toISO(),
        validUntil: validUntil.toISO(),
      },
    }
  }

  /** Finds the reservation the QR or code points to (locking it inside a transaction). */
  private async resolve(input: TicketInput, trx?: TransactionClientContract): Promise<Resolved> {
    const query = Reservation.query({ client: trx })
    if (trx) query.forUpdate()

    let reservation: Reservation | null
    if (input.token) {
      const match = TOKEN_PATTERN.exec(input.token)
      if (!match) return { kind: 'forged' }
      reservation = await query.where('id', Number(match[1])).first()
      if (!reservation || !TicketQrService.matches(input.token, reservation)) {
        return { kind: 'forged' }
      }
    } else {
      reservation = await query.where('code', input.code!.toUpperCase()).first()
      if (!reservation) return { kind: 'unknown_code' }
    }
    const showtime = await Showtime.query({ client: trx })
      .where('id', reservation.showtimeId)
      .preload('movie', (m) => m.select('id', 'duration_min'))
      .firstOrFail()
    return { kind: 'found', reservation, showtime }
  }

  private assertFound(resolved: Resolved, input: TicketInput) {
    if (resolved.kind === 'forged') {
      throw fieldError('token', 'invalid', RESULT_MESSAGES.invalid)
    }
    if (resolved.kind === 'unknown_code') {
      throw new Exception(`No existe una reserva con el código ${input.code!.toUpperCase()}`, {
        status: 404,
      })
    }
    return resolved
  }

  /** What the door shows: the result, the reservation with its buyer, and the entry window. */
  private async outcome(result: ScanResult, reservationId: number) {
    const reservation = await ReservationQuery.byId(reservationId)
      .preload('user', (u) => u.select('id', 'full_name'))
      .firstOrFail()
    let checkedInByName: string | null = null
    if (reservation.checkedInBy) {
      const row = await db.from('users').where('id', reservation.checkedInBy).first()
      checkedInByName = row?.full_name ?? null
    }
    const { validFrom, validUntil } = TicketQrService.window(reservation.showtime)
    return {
      result,
      message: RESULT_MESSAGES[result],
      checkedInAt: reservation.checkedInAt,
      checkedInByName,
      validFrom,
      validUntil,
      reservation,
    }
  }
}
