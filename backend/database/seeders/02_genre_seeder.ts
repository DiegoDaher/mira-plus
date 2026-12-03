import { BaseSeeder } from '@adonisjs/lucid/seeders'
import Genre from '#models/genre'

export const GENRES = [
  { name: 'Acción', slug: 'accion' },
  { name: 'Animación', slug: 'animacion' },
  { name: 'Ciencia ficción', slug: 'ciencia-ficcion' },
  { name: 'Drama', slug: 'drama' },
  { name: 'Familiar', slug: 'familiar' },
  { name: 'Fantasía', slug: 'fantasia' },
]

export default class extends BaseSeeder {
  async run() {
    await Genre.updateOrCreateMany('slug', GENRES)
  }
}
