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

const cinemaFields = {
  name: vine.string().trim().minLength(3).maxLength(120),
  address: vine.string().trim().minLength(5).maxLength(255),
  city: vine.string().trim().minLength(2).maxLength(80),
}

/**
 * POST /api/v1/cinemas (admin). The slug is generated from the name.
 */
export const createCinemaValidator = vine.compile(vine.object(cinemaFields))

/**
 * PATCH /api/v1/cinemas/:id (admin). Every field optional.
 */
export const updateCinemaValidator = vine.compile(
  vine.object({
    name: cinemaFields.name.optional(),
    address: cinemaFields.address.optional(),
    city: cinemaFields.city.optional(),
  })
)
