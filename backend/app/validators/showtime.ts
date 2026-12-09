import vine from '@vinejs/vine'
import { DateTime } from 'luxon'
import { CINEMA_ZONE } from '#models/showtime'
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
