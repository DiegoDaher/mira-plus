import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { DateTime } from 'luxon'
import ConflictException from '#exceptions/conflict_exception'
import Cinema from '#models/cinema'
import Room, { type RoomFormat } from '#models/room'
import Seat, { type SeatType } from '#models/seat'
import { assertNoActiveReservations, fieldError } from '#services/helpers'

export type RoomLayout = {
  rows: number
  seatsPerRow: number
  vipRows?: string[]
  accessibleSeats?: string[]
}

const rowLetter = (index: number) => String.fromCharCode(65 + index)

/**
 * Requirement 17 (admin): rooms of a cinema and their seat layout.
 * A layout is rows A… × seats per row; whole rows can be VIP and single seats accessible.
 */
export default class RoomService {
  /** Room with its cinema, every seat and the layout it was generated with (editor). */
  async find(id: number) {
    const room = await Room.query()
      .where('id', id)
      .preload('cinema')
      .preload('seats', (s) => s.orderBy('row').orderBy('number'))
      .withCount('showtimes', (s) =>
        s
          .where('starts_at', '>=', DateTime.utc().toSQL({ includeOffset: false })!)
          .as('upcoming_showtimes')
      )
      .firstOrFail()
    const rows = [...new Set(room.seats.map((s) => s.row))]
    return {
      ...room.serialize(),
      upcomingShowtimes: Number(room.$extras.upcoming_showtimes),
      layout: {
        rows: rows.length,
        seatsPerRow: Math.max(0, ...room.seats.map((s) => s.number)),
        vipRows: rows.filter((r) => room.seats.some((s) => s.row === r && s.type === 'vip')),
        accessibleSeats: room.seats.filter((s) => s.type === 'accessible').map((s) => s.label),
      },
    }
  }

  async create(cinemaId: number, input: { name: string; format: RoomFormat } & RoomLayout) {
    await Cinema.findOrFail(cinemaId)
    const { name, format, ...layout } = input
    this.assertLayout(layout)
    await this.assertFreeName(cinemaId, name)
    const id = await db.transaction(async (trx) => {
      // A repeated name in the same cinema hits unique(cinema_id, name) → 409.
      const room = await Room.create({ cinemaId, name, format }, { client: trx })
      await this.generateSeats(room.id, layout, trx)
      return room.id
    })
    return this.find(id)
  }

  async update(id: number, input: { name?: string; format?: RoomFormat }) {
    const room = await Room.findOrFail(id)
    if (input.name && input.name !== room.name) await this.assertFreeName(room.cinemaId, input.name)
    await room.merge(input).save()
    return this.find(id)
  }

  /**
   * Replaces every seat. Not allowed while the room has upcoming showtimes (409):
   * their seat maps (and the seats people booked) would change under them.
   */
  async replaceSeats(id: number, layout: RoomLayout) {
    this.assertLayout(layout)
    await db.transaction(async (trx) => {
      const room = await Room.query({ client: trx }).where('id', id).forUpdate().firstOrFail()
      const [{ total }] = await trx
        .from('showtimes')
        .where('room_id', room.id)
        .where('starts_at', '>=', DateTime.utc().toSQL({ includeOffset: false })!)
        .count('* as total')
      if (Number(total) > 0) {
        throw new ConflictException(
          `No se puede cambiar el mapa de «${room.name}»: tiene ${total} ${
            Number(total) === 1 ? 'función próxima' : 'funciones próximas'
          }`,
          [{ rule: 'upcoming_showtimes', message: `${total}`, meta: { showtimes: Number(total) } }]
        )
      }
      await trx.from('seats').where('room_id', room.id).delete()
      await this.generateSeats(room.id, layout, trx)
    })
    return this.find(id)
  }

  async delete(id: number) {
    const room = await Room.query().where('id', id).preload('cinema').firstOrFail()
    await assertNoActiveReservations({ roomId: id }, `«${room.name}» de ${room.cinema.name}`)
    await room.delete()
  }

  private async assertFreeName(cinemaId: number, name: string) {
    const taken = await Room.query().where({ cinemaId, name }).first()
    if (taken) throw new ConflictException(`Este cine ya tiene una sala llamada «${name}»`)
  }

  /** VIP rows and accessible seats must exist in the layout (422 on the field). */
  private assertLayout(layout: RoomLayout) {
    const letters = Array.from({ length: layout.rows }, (_, i) => rowLetter(i))
    const outside = (layout.vipRows ?? []).filter((r) => !letters.includes(r))
    if (outside.length > 0) {
      throw fieldError(
        'vipRows',
        'in_layout',
        `Las filas ${outside.join(', ')} no existen en la sala`
      )
    }
    const wrong = (layout.accessibleSeats ?? []).filter((label) => {
      const number = Number(label.slice(1))
      return !letters.includes(label[0]) || number < 1 || number > layout.seatsPerRow
    })
    if (wrong.length > 0) {
      throw fieldError(
        'accessibleSeats',
        'in_layout',
        `Los asientos ${wrong.join(', ')} no existen en la sala`
      )
    }
  }

  private async generateSeats(roomId: number, layout: RoomLayout, trx: TransactionClientContract) {
    const vip = new Set(layout.vipRows ?? [])
    const accessible = new Set(layout.accessibleSeats ?? [])
    const typeOf = (row: string, number: number): SeatType =>
      accessible.has(`${row}${number}`) ? 'accessible' : vip.has(row) ? 'vip' : 'standard'
    await Seat.createMany(
      Array.from({ length: layout.rows }, (_, r) => rowLetter(r)).flatMap((row) =>
        Array.from({ length: layout.seatsPerRow }, (_, i) => ({
          roomId,
          row,
          number: i + 1,
          type: typeOf(row, i + 1),
        }))
      ),
      { client: trx }
    )
  }
}
