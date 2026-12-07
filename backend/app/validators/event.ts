import vine from '@vinejs/vine'
import type { Database } from '@adonisjs/lucid/database'
import { EVENT_TYPES } from '#models/event'

const isoDate = () => vine.date({ formats: ['iso8601'] })

const existsIn = (table: string) => async (db: Database, value: number) => {
  const row = await db.from(table).where('id', value).first()
  return !!row
}

/**
 * GET /api/v1/events?type=&cinema=&from=&to=&includePast=&page=&perPage=
 */
export const listEventsValidator = vine.compile(
  vine.object({
    type: vine.enum(EVENT_TYPES).optional(),
    cinema: vine
      .string()
      .trim()
      .regex(/^[a-z0-9-]+$/)
      .maxLength(140)
      .optional(),
    from: isoDate().optional(),
    to: isoDate().optional(),
    includePast: vine.boolean().optional(),
    page: vine.number().withoutDecimals().min(1).optional(),
    perPage: vine.number().withoutDecimals().range([1, 50]).optional(),
  })
)

/**
 * GET|PATCH|DELETE /api/v1/events/:id
 */
export const eventIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: vine.number().withoutDecimals().positive() }),
  })
)

const eventFields = {
  cinemaId: vine.number().withoutDecimals().positive().exists(existsIn('cinemas')),
  title: vine.string().trim().minLength(3).maxLength(150),
  type: vine.enum(EVENT_TYPES),
  description: vine.string().trim().minLength(10).maxLength(5000),
  posterUrl: vine
    .string()
    .trim()
    .url({ require_protocol: true, protocols: ['http', 'https'] })
    .maxLength(500)
    .nullable(),
  startsAt: isoDate(),
  endsAt: isoDate().nullable(),
  price: vine.number().min(0).max(99999).decimal([0, 2]).nullable(),
  capacity: vine.number().withoutDecimals().range([1, 100000]).nullable(),
  movieIds: vine
    .array(vine.number().withoutDecimals().positive().exists(existsIn('movies')))
    .maxLength(30)
    .distinct(),
}

/**
 * POST /api/v1/events (admin). movieIds order = screening order.
 */
export const createEventValidator = vine.compile(
  vine.object({
    ...eventFields,
    posterUrl: eventFields.posterUrl.optional(),
    endsAt: eventFields.endsAt.optional(),
    price: eventFields.price.optional(),
    capacity: eventFields.capacity.optional(),
    movieIds: eventFields.movieIds.optional(),
  })
)

/**
 * PATCH /api/v1/events/:id (admin). Every field optional.
 */
export const updateEventValidator = vine.compile(
  vine.object({
    cinemaId: eventFields.cinemaId.optional(),
    title: eventFields.title.optional(),
    type: eventFields.type.optional(),
    description: eventFields.description.optional(),
    posterUrl: eventFields.posterUrl.optional(),
    startsAt: eventFields.startsAt.optional(),
    endsAt: eventFields.endsAt.optional(),
    price: eventFields.price.optional(),
    capacity: eventFields.capacity.optional(),
    movieIds: eventFields.movieIds.optional(),
  })
)
