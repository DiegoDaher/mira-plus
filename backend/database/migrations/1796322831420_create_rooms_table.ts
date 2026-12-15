import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Requirement 13: each cinema has several rooms (salas). The format (2D, 3D, IMAX)
 * belongs to the room and sets the base price of its showtimes.
 */
export default class extends BaseSchema {
  protected tableName = 'rooms'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table
        .integer('cinema_id')
        .unsigned()
        .notNullable()
        .references('cinemas.id')
        .onDelete('CASCADE')
      table.string('name', 40).notNullable()
      table.enum('format', ['2D', '3D', 'IMAX']).notNullable().defaultTo('2D')
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      table.unique(['cinema_id', 'name'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
