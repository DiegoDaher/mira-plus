import vine from '@vinejs/vine'

/**
 * GET /api/v1/cinemas?city=
 */
export const listCinemasValidator = vine.compile(
  vine.object({
    city: vine.string().trim().minLength(2).maxLength(80).optional(),
  })
)

/**
 * GET /api/v1/cinemas/:id
 */
export const cinemaIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: vine.number().withoutDecimals().positive() }),
  })
)
