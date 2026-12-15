import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Requirement 14: a screening of a movie in a room. `starts_at` is stored in UTC;
 * the API filters by local day (America/Mexico_City).
 */
export default class extends BaseSchema {
  protected tableName = 'showtimes'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.integer('movie_id').unsigned().notNullable().references('movies.id').onDelete('CASCADE')
      table.integer('room_id').unsigned().notNullable().references('rooms.id').onDelete('CASCADE')
      table.dateTime('starts_at').notNullable()
      table.decimal('price', 8, 2).notNullable()
      table.enum('language', ['dub', 'sub']).notNullable().defaultTo('sub')
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      table.unique(['room_id', 'starts_at'])
      table.index(['movie_id', 'starts_at'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
