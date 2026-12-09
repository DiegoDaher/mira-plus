import vine from '@vinejs/vine'

/**
 * POST /api/v1/genres · PATCH /api/v1/genres/:id (admin). A repeated name → 409.
 */
export const genreValidator = vine.compile(
  vine.object({
    name: vine.string().trim().minLength(2).maxLength(60),
  })
)

/**
 * PATCH|DELETE /api/v1/genres/:id
 */
export const genreIdValidator = vine.compile(
  vine.object({
    params: vine.object({ id: vine.number().withoutDecimals().positive() }),
  })
)
