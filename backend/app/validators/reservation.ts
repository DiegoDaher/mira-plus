import vine from '@vinejs/vine'
import { MAX_SEATS_PER_RESERVATION } from '#models/reservation'
import { existsIn } from '#validators/helpers'

const id = () => vine.number().withoutDecimals().positive()

/**
 * POST /api/v1/reservations { showtimeId, seatIds[] }
 * 1–8 distinct seat ids; that they belong to the showtime's room is checked in the service.
 */
export const createReservationValidator = vine.compile(
  vine.object({
    showtimeId: id().exists(existsIn('showtimes')),
    seatIds: vine.array(id()).minLength(1).maxLength(MAX_SEATS_PER_RESERVATION).distinct(),
  })
)

/**
 * GET /api/v1/reservations/me?scope=upcoming|past
 */
export const listReservationsValidator = vine.compile(
  vine.object({
    scope: vine.enum(['upcoming', 'past']).optional(),
  })
)

/**
 * GET /api/v1/reservations/:id · PATCH /api/v1/reservations/:id/cancel
 */
export const reservationIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: id() }),
  })
)
