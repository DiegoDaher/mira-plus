import { DateTime } from 'luxon'
import User from '#models/user'
import UserPreference from '#models/user_preference'
import type { AccessToken } from '@adonisjs/auth/access_tokens'

/** Recordarme: duración del token según la casilla del login. */
export const TOKEN_TTL = { remember: '30 days', session: '1 day' } as const

/** MySQL `timestamp` guarda segundos: se trunca para que lo respondido sea igual a lo guardado. */
const now = () => DateTime.now().startOf('second')

export type AuthPayload = {
  user: User
  token: { type: 'bearer'; value: string; expiresAt: Date | null }
  /** Último acceso antes de este login (null en el primero). */
  previousLoginAt: DateTime | null
}

export default class AuthService {
  async register(data: { fullName: string; email: string; password: string }) {
    const user = await User.create({ ...data, role: 'user', lastLoginAt: now() })
    await UserPreference.create({ userId: user.id })
    return this.issueToken(user, true, null)
  }

  /**
   * Throws E_INVALID_CREDENTIALS (401) when email or password do not match.
   */
  async login(email: string, password: string, remember = true) {
    const user = await User.verifyCredentials(email, password)
    const previousLoginAt = user.lastLoginAt
    user.lastLoginAt = now()
    await user.save()
    return this.issueToken(user, remember, previousLoginAt)
  }

  /**
   * Revokes only the token used in the current request.
   */
  async logout(user: User, token: AccessToken) {
    await User.accessTokens.delete(user, token.identifier)
  }

  private async issueToken(
    user: User,
    remember: boolean,
    previousLoginAt: DateTime | null
  ): Promise<AuthPayload> {
    const kind = remember ? 'remember' : 'session'
    const token = await User.accessTokens.create(user, ['*'], {
      expiresIn: TOKEN_TTL[kind],
      name: kind,
    })
    return {
      user,
      token: { type: 'bearer', value: token.value!.release(), expiresAt: token.expiresAt },
      previousLoginAt,
    }
  }
}
