import { BaseSeeder } from '@adonisjs/lucid/seeders'
import User from '#models/user'

/**
 * Development-only test accounts (documented in the root README).
 */
export default class extends BaseSeeder {
  async run() {
    await User.updateOrCreateMany('email', [
      {
        fullName: 'Admin Mira+',
        email: 'admin@miraplus.test',
        password: 'Admin123!',
        role: 'admin',
      },
      {
        fullName: 'Usuario Demo',
        email: 'user@miraplus.test',
        password: 'User123!',
        role: 'user',
      },
    ])
  }
}
