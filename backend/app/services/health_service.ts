import db from '@adonisjs/lucid/services/db'

export default class HealthService {
  async check() {
    let dbStatus: 'up' | 'down' = 'up'
    try {
      await db.rawQuery('SELECT 1')
    } catch {
      dbStatus = 'down'
    }
    return {
      status: dbStatus === 'up' ? 'ok' : 'degraded',
      db: dbStatus,
      app: 'mira-plus-api',
      version: 'v1',
      time: new Date().toISOString(),
    }
  }
}
