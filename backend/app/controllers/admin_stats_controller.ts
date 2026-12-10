import { inject } from '@adonisjs/core'
import AdminStatsService from '#services/admin_stats_service'

/**
 * Requirement 17: overview of the admin panel (auth + role admin).
 */
@inject()
export default class AdminStatsController {
  constructor(private adminStatsService: AdminStatsService) {}

  async show() {
    return { data: await this.adminStatsService.overview() }
  }
}
