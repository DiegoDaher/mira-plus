import db from '@adonisjs/lucid/services/db'
import type { AccessToken } from '@adonisjs/auth/access_tokens'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import hash from '@adonisjs/core/services/hash'
import { errors as vineErrors } from '@vinejs/vine'
import User from '#models/user'
import UserPreference, { type Classification, type Language } from '#models/user_preference'

export type PreferencesInput = {
  preferredLanguage?: Language
  preferredClassification?: Classification | null
  notifyReleases?: boolean
  notifyEvents?: boolean
  favoriteGenreIds?: number[]
}

export default class ProfileService {
  /**
   * User + preferences + favorite genres in one payload:
   * { id, fullName, email, role, avatarUrl, preferences: { ..., favoriteGenres } }
   */
  async show(user: User) {
    const preference = await this.ensurePreference(user)
    await user.load('favoriteGenres', (q) => q.orderBy('name'))
    const { favoriteGenres, ...account } = user.serialize()
    return { ...account, preferences: { ...preference.serialize(), favoriteGenres } }
  }

  async updateProfile(user: User, data: { fullName?: string; avatarUrl?: string | null }) {
    user.merge(data)
    await user.save()
    return this.show(user)
  }

  async updatePreferences(user: User, data: PreferencesInput) {
    const { favoriteGenreIds, ...fields } = data
    await db.transaction(async (trx) => {
      user.useTransaction(trx)
      const preference = await this.ensurePreference(user, trx)
      preference.merge(fields)
      await preference.save()
      if (favoriteGenreIds) {
        await user.related('favoriteGenres').sync(favoriteGenreIds, true, trx)
      }
    })
    return this.show(user)
  }

  /**
   * Checks the current password, saves the new one and revokes every
   * other token so old sessions are closed.
   */
  async changePassword(
    user: User,
    currentPassword: string,
    newPassword: string,
    keepTokenId?: AccessToken['identifier']
  ) {
    const valid = await hash.verify(user.password, currentPassword)
    if (!valid) {
      throw new vineErrors.E_VALIDATION_ERROR([
        {
          field: 'currentPassword',
          rule: 'current_password',
          message: 'La contraseña actual no es correcta',
        },
      ])
    }
    user.password = newPassword
    await user.save()

    const tokens = await User.accessTokens.all(user)
    for (const token of tokens) {
      if (String(token.identifier) !== String(keepTokenId)) {
        await User.accessTokens.delete(user, token.identifier)
      }
    }
  }

  /** Default preferences are created lazily, so older accounts also get them. */
  async ensurePreference(user: User, trx?: TransactionClientContract) {
    return UserPreference.firstOrCreate(
      { userId: user.id },
      { preferredLanguage: 'es', notifyReleases: true, notifyEvents: true },
      trx ? { client: trx } : undefined
    )
  }
}
