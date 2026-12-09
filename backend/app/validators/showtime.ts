import vine from '@vinejs/vine'
import { DateTime } from 'luxon'
import { CINEMA_ZONE, SHOWTIME_LANGUAGES } from '#models/showtime'
import { existsIn } from '#validators/helpers'

/** How far ahead the schedule can be browsed. */
export const SHOWTIME_DAYS_AHEAD = 14

const id = () => vine.number().withoutDecimals().positive()
const localDay = (plusDays = 0) =>
  DateTime.now().setZone(CINEMA_ZONE).plus({ days: plusDays }).toISODate()!

/**
 * GET /api/v1/showtimes?movieId=&cinemaId=&date=YYYY-MM-DD
 * At least one of movieId / cinemaId. `date` is a local day from today up to 14 days ahead.
 */
export const listShowtimesValidator = vine.compile(
  vine.object({
    movieId: id().exists(existsIn('movies')).optional().requiredIfMissing('cinemaId'),
    cinemaId: id().exists(existsIn('cinemas')).optional(),
    date: vine
      .date({ formats: ['YYYY-MM-DD'] })
      .afterOrEqual(() => localDay(), { compare: 'day', format: 'YYYY-MM-DD' })
      .beforeOrEqual(() => localDay(SHOWTIME_DAYS_AHEAD), { compare: 'day', format: 'YYYY-MM-DD' })
      .optional(),
  })
)

/**
 * GET /api/v1/showtimes/:id
 */
export const showtimeIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: id() }),
  })
)

const showtimeFields = {
  movieId: id().exists(existsIn('movies')),
  roomId: id().exists(existsIn('rooms')),
  startsAt: vine.date({ formats: ['iso8601'] }),
  price: vine.number().min(0).max(9999).decimal([0, 2]),
  language: vine.enum(SHOWTIME_LANGUAGES),
}

/**
 * POST /api/v1/showtimes (admin). Must start in the future and not overlap
 * another showtime of the room (checked in the service: 422 on startsAt).
 */
export const createShowtimeValidator = vine.compile(vine.object(showtimeFields))

/**
 * PATCH /api/v1/showtimes/:id (admin). Every field optional.
 */
export const updateShowtimeValidator = vine.compile(
  vine.object({
    movieId: showtimeFields.movieId.optional(),
    roomId: showtimeFields.roomId.optional(),
    startsAt: showtimeFields.startsAt.optional(),
    price: showtimeFields.price.optional(),
    language: showtimeFields.language.optional(),
  })
)

/**
 * GET /api/v1/admin/showtimes?cinemaId=&movieId=&date=&includePast=&page=&perPage=
 * Any day (past included on demand), with confirmed reservations per showtime.
 */
export const adminListShowtimesValidator = vine.compile(
  vine.object({
    movieId: id().optional(),
    cinemaId: id().optional(),
    date: vine.date({ formats: ['YYYY-MM-DD'] }).optional(),
    includePast: vine.boolean().optional(),
    page: vine.number().withoutDecimals().min(1).optional(),
    perPage: vine.number().withoutDecimals().range([1, 100]).optional(),
  })
)
