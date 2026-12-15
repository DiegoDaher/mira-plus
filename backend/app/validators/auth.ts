import vine from '@vinejs/vine'

/**
 * POST /api/v1/auth/register
 */
export const registerValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(120),
    email: vine
      .string()
      .trim()
      .email()
      .normalizeEmail({ all_lowercase: true })
      .maxLength(254)
      .unique(async (db, value) => {
        const user = await db.from('users').where('email', value).first()
        return !user
      }),
    password: vine.string().minLength(8).maxLength(72).confirmed({
      confirmationField: 'passwordConfirmation',
    }),
  })
)

/**
 * POST /api/v1/auth/login
 */
export const loginValidator = vine.compile(
  vine.object({
    email: vine.string().trim().email().normalizeEmail({ all_lowercase: true }),
    password: vine.string().minLength(1).maxLength(72),
    /** Recordarme: true (por defecto) = token de 30 días; false = 1 día. */
    remember: vine.boolean({ strict: true }).optional(),
  })
)
