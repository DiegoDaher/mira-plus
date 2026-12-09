import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Requirement 15: a simulated booking. `seat_labels` keeps a snapshot ("F7, F8")
 * so a cancelled reservation still shows its seats after they are released.
 */
export default class extends BaseSchema {
  protected tableName = 'reservations'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('users.id').onDelete('CASCADE')
      table
        .integer('showtime_id')
        .unsigned()
        .notNullable()
        .references('showtimes.id')
        .onDelete('CASCADE')
      table.string('code', 12).notNullable().unique()
      table.enum('status', ['confirmed', 'cancelled']).notNullable().defaultTo('confirmed')
      table.decimal('total', 8, 2).notNullable()
      table.string('seat_labels', 255).notNullable()
      table.timestamp('cancelled_at').nullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      table.index(['user_id', 'status'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
