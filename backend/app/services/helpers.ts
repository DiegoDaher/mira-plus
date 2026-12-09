import string from '@adonisjs/core/helpers/string'
import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { errors as vineErrors } from '@vinejs/vine'
import { DateTime } from 'luxon'
import ConflictException from '#exceptions/conflict_exception'

/**
 * Shared helpers for the admin write services (movies, genres, cinemas, rooms, showtimes).
 */

/** `base-title`, `base-title-2`… the first slug not used in `table`. */
export async function uniqueSlug(
  table: string,
  text: string,
  options: { fallback: string; maxLength: number; trx?: TransactionClientContract }
) {
  const client = options.trx ?? db
  const base =
    string.slug(text, { lower: true, strict: true }).slice(0, options.maxLength - 4) ||
    options.fallback
  let slug = base
  for (let n = 2; await client.from(table).where('slug', slug).first(); n++) {
    slug = `${base}-${n}`
  }
  return slug
}

/** A 422 with the same shape VineJS produces, for rules that need the database. */
export function fieldError(field: string, rule: string, message: string) {
  return new vineErrors.E_VALIDATION_ERROR([{ field, rule, message }])
}

export type ReservationScope =
  { movieId: number } | { roomId: number } | { cinemaId: number } | { showtimeId: number }

/**
 * Deletion rule of the admin panel: nothing that still has confirmed reservations
 * for a showtime that has not started can be deleted (409, with how many there are).
 * Without them the delete cascades (showtimes, seats, past reservations).
 */
export async function assertNoActiveReservations(
  scope: ReservationScope,
  what: string,
  trx?: TransactionClientContract
) {
  const query = (trx ?? db)
    .from('reservations')
    .join('showtimes', 'showtimes.id', 'reservations.showtime_id')
    .where('reservations.status', 'confirmed')
    .where('showtimes.starts_at', '>=', DateTime.utc().toSQL({ includeOffset: false })!)
  if ('movieId' in scope) query.where('showtimes.movie_id', scope.movieId)
  if ('roomId' in scope) query.where('showtimes.room_id', scope.roomId)
  if ('showtimeId' in scope) query.where('showtimes.id', scope.showtimeId)
  if ('cinemaId' in scope) {
    query.join('rooms', 'rooms.id', 'showtimes.room_id').where('rooms.cinema_id', scope.cinemaId)
  }
  const [{ total }] = await query.count('* as total')
  const count = Number(total)
  if (count > 0) {
    throw new ConflictException(
      `No se puede eliminar ${what}: tiene ${count} ${
        count === 1 ? 'reserva confirmada' : 'reservas confirmadas'
      } en funciones próximas`,
      [{ rule: 'active_reservations', message: `${count}`, meta: { reservations: count } }]
    )
  }
}
