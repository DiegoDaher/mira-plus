import vine from '@vinejs/vine'
import { CLASSIFICATIONS, LANGUAGES } from '#models/user_preference'

/**
 * PATCH /api/v1/users/me
 */
export const updateProfileValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(120).optional(),
    avatarUrl: vine
      .string()
      .trim()
      .url({ require_protocol: true, protocols: ['http', 'https'] })
      .maxLength(500)
      .nullable()
      .optional(),
  })
)

/**
 * PUT /api/v1/users/me/preferences
 * Every field is optional; omitted fields keep their value.
 */
export const updatePreferencesValidator = vine.compile(
  vine.object({
    preferredLanguage: vine.enum(LANGUAGES).optional(),
    preferredClassification: vine.enum(CLASSIFICATIONS).nullable().optional(),
    notifyReleases: vine.boolean().optional(),
    notifyEvents: vine.boolean().optional(),
    favoriteGenreIds: vine
      .array(
        vine
          .number()
          .withoutDecimals()
          .positive()
          .exists(async (db, value) => {
            const genre = await db.from('genres').where('id', value).first()
            return !!genre
          })
      )
      .maxLength(20)
      .distinct()
      .optional(),
  })
)

/**
 * PATCH /api/v1/users/me/password
 */
export const changePasswordValidator = vine.compile(
  vine.object({
    currentPassword: vine.string().minLength(1).maxLength(72),
    password: vine.string().minLength(8).maxLength(72).confirmed({
      confirmationField: 'passwordConfirmation',
    }),
  })
)
