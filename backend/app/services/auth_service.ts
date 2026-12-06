import User from '#models/user'
import UserPreference from '#models/user_preference'
import type { AccessToken } from '@adonisjs/auth/access_tokens'

export type AuthPayload = { user: User; token: { type: 'bearer'; value: string } }

export default class AuthService {
  async register(data: { fullName: string; email: string; password: string }) {
    const user = await User.create({ ...data, role: 'user' })
    await UserPreference.create({ userId: user.id })
    return this.issueToken(user)
  }

  /**
   * Throws E_INVALID_CREDENTIALS (401) when email or password do not match.
   */
  async login(email: string, password: string) {
    const user = await User.verifyCredentials(email, password)
    return this.issueToken(user)
  }

  /**
   * Revokes only the token used in the current request.
   */
  async logout(user: User, token: AccessToken) {
    await User.accessTokens.delete(user, token.identifier)
  }

  private async issueToken(user: User): Promise<AuthPayload> {
    const token = await User.accessTokens.create(user, ['*'], { expiresIn: '30 days' })
    return { user, token: { type: 'bearer', value: token.value!.release() } }
  }
}
