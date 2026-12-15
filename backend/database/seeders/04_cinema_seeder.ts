import { BaseSeeder } from '@adonisjs/lucid/seeders'
import Cinema from '#models/cinema'

/**
 * Sample venues (requirement 13). Their rooms and seats come from 08_room_seat_seeder.
 */
export default class extends BaseSeeder {
  async run() {
    await Cinema.updateOrCreateMany('slug', [
      {
        name: 'Mira+ Centro',
        slug: 'mira-centro',
        address: 'Av. Juárez 120, Centro',
        city: 'Durango',
      },
      {
        name: 'Mira+ Paseo',
        slug: 'mira-paseo',
        address: 'Blvd. Felipe Pescador 1401, Plaza Paseo',
        city: 'Durango',
      },
      {
        name: 'Mira+ Cineteca',
        slug: 'mira-cineteca',
        address: 'Calle Negrete 806, Zona Centro',
        city: 'Durango',
      },
    ])
  }
}
