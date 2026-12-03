import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import HealthService from '#services/health_service'

@inject()
export default class HealthController {
  constructor(private healthService: HealthService) {}

  async show({ response }: HttpContext) {
    const health = await this.healthService.check()
    return response.status(health.db === 'up' ? 200 : 503).send(health)
  }
}
