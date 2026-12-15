import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import ProfileService from '#services/profile_service'
import {
  changePasswordValidator,
  updatePreferencesValidator,
  updateProfileValidator,
} from '#validators/profile'

/**
 * Everything under /users/me. The `auth` middleware guarantees a user.
 */
@inject()
export default class ProfileController {
  constructor(private profileService: ProfileService) {}

  async show({ auth }: HttpContext) {
    return { data: await this.profileService.show(auth.getUserOrFail()) }
  }

  async update({ auth, request }: HttpContext) {
    const data = await request.validateUsing(updateProfileValidator)
    return { data: await this.profileService.updateProfile(auth.getUserOrFail(), data) }
  }

  async updatePreferences({ auth, request }: HttpContext) {
    const data = await request.validateUsing(updatePreferencesValidator)
    return { data: await this.profileService.updatePreferences(auth.getUserOrFail(), data) }
  }

  async changePassword({ auth, request, response }: HttpContext) {
    const { currentPassword, password } = await request.validateUsing(changePasswordValidator)
    const user = auth.getUserOrFail()
    await this.profileService.changePassword(
      user,
      currentPassword,
      password,
      user.currentAccessToken.identifier
    )
    return response.noContent()
  }
}
