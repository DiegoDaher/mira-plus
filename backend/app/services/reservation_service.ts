import { randomInt } from 'node:crypto'
import { Exception } from '@adonisjs/core/exceptions'
import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { DateTime } from 'luxon'
import ConflictException from '#exceptions/conflict_exception'
import Reservation from '#models/reservation'
import Seat, { SEAT_SURCHARGE } from '#models/seat'
import Showtime from '#models/showtime'
import type User from '#models/user'
import ReservationQuery, {
  type AdminReservationFilters,
  type ReservationScope,
} from '#queries/reservation_query'

/** Ticket alphabet without look-alikes (0/O, 1/I). */
const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'

const unprocessable = (message: string) => new Exception(message, { status: 422 })

export default class ReservationService {
  /**
   * Requirement 15. Everything happens in one transaction:
   * 1. lock the showtime row (FOR UPDATE), so bookings of the same showtime run one at a time;
   * 2. check the showtime has not started and the seats belong to its room (422);
   * 3. check none of the seats is taken (409, listing them in errors[]);
   * 4. insert the reservation and its seats. unique(showtime_id, seat_id) is the last line
   *    of defense: a duplicate there becomes ER_DUP_ENTRY → 409.
   */
  async create(user: User, data: { showtimeId: number; seatIds: number[] }) {
    const id = await db.transaction(async (trx) => {
      const showtime = await Showtime.query({ client: trx })
        .where('id', data.showtimeId)
        .forUpdate()
        .firstOrFail()
      if (showtime.startsAt <= DateTime.now()) {
        throw unprocessable('Esta función ya comenzó; elige otro horario')
      }

      const seats = await Seat.query({ client: trx }).whereIn('id', data.seatIds)
      if (seats.length !== data.seatIds.length || seats.some((s) => s.roomId !== showtime.roomId)) {
        throw unprocessable('Algunos asientos no pertenecen a la sala de esta función')
      }

      const taken: { seat_id: number }[] = await trx
        .from('reservation_seats')
        .where('showtime_id', showtime.id)
        .whereIn('seat_id', data.seatIds)
        .select('seat_id')
      if (taken.length > 0) {
        const takenIds = new Set(taken.map((t) => t.seat_id))
        const lost = seats.filter((s) => takenIds.has(s.id))
        throw new ConflictException(
          `${lost.length === 1 ? 'El asiento' : 'Los asientos'} ${this.labels(lost)} ya ${
            lost.length === 1 ? 'fue reservado' : 'fueron reservados'
          }; elige otro lugar`,
          lost.map((s) => ({
            field: 'seatIds',
            rule: 'taken',
            message: s.label,
            meta: { seatId: s.id },
          }))
        )
      }

      const ordered = [...seats].sort((a, b) => a.row.localeCompare(b.row) || a.number - b.number)
      const prices = ordered.map((s) => showtime.price + SEAT_SURCHARGE[s.type])
      const reservation = await Reservation.create(
        {
          userId: user.id,
          showtimeId: showtime.id,
          code: await this.uniqueCode(trx),
          status: 'confirmed',
          total: prices.reduce((sum, p) => sum + p, 0),
          seatLabels: this.labels(ordered),
        },
        { client: trx }
      )
      await trx
        .insertQuery()
        .table('reservation_seats')
        .multiInsert(
          ordered.map((s, i) => ({
            reservation_id: reservation.id,
            showtime_id: showtime.id,
            seat_id: s.id,
            price: prices[i],
          }))
        )
      return reservation.id
    })
    return ReservationQuery.byId(id).firstOrFail()
  }

  async listForUser(user: User, scope: ReservationScope) {
    return ReservationQuery.forUser(user.id, scope)
  }

  /** The owner, or an admin. */
  async find(user: User, id: number) {
    const reservation = await ReservationQuery.byId(id).firstOrFail()
    if (reservation.userId !== user.id && user.role !== 'admin') {
      throw new Exception('Esta reserva no es tuya', { status: 403 })
    }
    return reservation
  }

  /** Requirement 17 (admin): every reservation, paginated. */
  async adminList(filters: AdminReservationFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 30, ...rest } = filters
    return ReservationQuery.admin(rest).paginate(page, perPage)
  }

  /**
   * Only the owner (or an admin from the panel, `asAdmin`), only before the showtime
   * starts. Frees the seats (deletes its reservation_seats) and keeps it as "cancelled".
   */
  async cancel(user: User, id: number, { asAdmin = false } = {}) {
    await db.transaction(async (trx) => {
      const reservation = await Reservation.query({ client: trx })
        .where('id', id)
        .forUpdate()
        .firstOrFail()
      if (reservation.userId !== user.id && !(asAdmin && user.role === 'admin')) {
        throw new Exception('Solo puedes cancelar tus propias reservas', { status: 403 })
      }
      if (reservation.status === 'cancelled') {
        throw new ConflictException('Esta reserva ya estaba cancelada')
      }
      // PLUS: once the ticket entered the room the booking can no longer be undone.
      if (reservation.checkedInAt) {
        throw new ConflictException('Este boleto ya se usó para entrar; no se puede cancelar')
      }
      const showtime = await Showtime.findOrFail(reservation.showtimeId, { client: trx })
      if (showtime.startsAt <= DateTime.now()) {
        throw unprocessable('La función ya comenzó; esta reserva ya no se puede cancelar')
      }
      await trx.from('reservation_seats').where('reservation_id', reservation.id).delete()
      reservation.merge({ status: 'cancelled', cancelledAt: DateTime.now() })
      await reservation.save()
    })
    return ReservationQuery.byId(id).firstOrFail()
  }

  private labels(seats: Seat[]) {
    return seats.map((s) => s.label).join(', ')
  }

  private async uniqueCode(trx: TransactionClientContract) {
    for (;;) {
      const code = `MP-${Array.from({ length: 5 }, () => CODE_ALPHABET[randomInt(CODE_ALPHABET.length)]).join('')}`
      const clash = await trx.from('reservations').where('code', code).first()
      if (!clash) return code
    }
  }
}
