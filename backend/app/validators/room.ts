import vine from '@vinejs/vine'
import { ROOM_FORMATS } from '#models/room'

/** Rows are letters A, B, C…; at most 26 rows and 30 seats per row. */
export const MAX_ROWS = 26
export const MAX_SEATS_PER_ROW = 30

const id = () => vine.number().withoutDecimals().positive()

const layoutFields = {
  rows: vine.number().withoutDecimals().range([1, MAX_ROWS]),
  seatsPerRow: vine.number().withoutDecimals().range([1, MAX_SEATS_PER_ROW]),
  vipRows: vine
    .array(
      vine
        .string()
        .trim()
        .toUpperCase()
        .regex(/^[A-Z]$/)
    )
    .distinct()
    .optional(),
  accessibleSeats: vine
    .array(
      vine
        .string()
        .trim()
        .toUpperCase()
        .regex(/^[A-Z][0-9]{1,2}$/)
    )
    .distinct()
    .maxLength(60)
    .optional(),
}

const roomFields = {
  name: vine.string().trim().minLength(1).maxLength(60),
  format: vine.enum(ROOM_FORMATS),
}

/**
 * GET|PATCH|DELETE /api/v1/rooms/:id · PUT /api/v1/rooms/:id/seats
 * POST /api/v1/cinemas/:id/rooms (the id is the cinema's)
 */
export const roomIdValidator = vine.compile(vine.object({ params: vine.object({ id: id() }) }))

/**
 * POST /api/v1/cinemas/:id/rooms (admin): the room and its generated seats.
 * The rows/VIP/accessible labels are checked against the layout in the service.
 */
export const createRoomValidator = vine.compile(vine.object({ ...roomFields, ...layoutFields }))

/**
 * PATCH /api/v1/rooms/:id (admin)
 */
export const updateRoomValidator = vine.compile(
  vine.object({ name: roomFields.name.optional(), format: roomFields.format.optional() })
)

/**
 * PUT /api/v1/rooms/:id/seats (admin): regenerates every seat of the room.
 */
export const roomLayoutValidator = vine.compile(vine.object(layoutFields))
