import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Seats held by a reservation. `unique(showtime_id, seat_id)` makes a double booking
 * impossible at the database level; cancelling deletes these rows to free the seats.
 */
export default class extends BaseSchema {
  protected tableName = 'reservation_seats'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table
        .integer('reservation_id')
        .unsigned()
        .notNullable()
        .references('reservations.id')
        .onDelete('CASCADE')
      table
        .integer('showtime_id')
        .unsigned()
        .notNullable()
        .references('showtimes.id')
        .onDelete('CASCADE')
      table.integer('seat_id').unsigned().notNullable().references('seats.id').onDelete('CASCADE')
      table.decimal('price', 8, 2).notNullable()
      table.primary(['reservation_id', 'seat_id'])
      table.unique(['showtime_id', 'seat_id'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
