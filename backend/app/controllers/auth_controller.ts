import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import AuthService from '#services/auth_service'
import { loginValidator, registerValidator } from '#validators/auth'

@inject()
export default class AuthController {
  constructor(private authService: AuthService) {}

  async register({ request, response }: HttpContext) {
    const data = await request.validateUsing(registerValidator)
    const payload = await this.authService.register(data)
    return response.created({ data: payload })
  }

  async login({ request }: HttpContext) {
    const { email, password, remember } = await request.validateUsing(loginValidator)
    return { data: await this.authService.login(email, password, remember ?? true) }
  }

  async logout({ auth, response }: HttpContext) {
    const user = auth.getUserOrFail()
    await this.authService.logout(user, user.currentAccessToken)
    return response.noContent()
  }

  async me({ auth }: HttpContext) {
    return { data: auth.getUserOrFail() }
  }
}
