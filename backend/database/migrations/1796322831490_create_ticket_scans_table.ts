import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * PLUS · bitácora de accesos: cada intento de validar un boleto en la entrada,
 * válido o no. `reservation_id` queda nulo cuando el QR o el código no corresponden a nada.
 */
export default class extends BaseSchema {
  protected tableName = 'ticket_scans'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table
        .integer('reservation_id')
        .unsigned()
        .nullable()
        .references('reservations.id')
        .onDelete('CASCADE')
      table.integer('scanned_by').unsigned().nullable().references('users.id').onDelete('SET NULL')
      table
        .enum('result', ['valid', 'already_used', 'cancelled', 'too_early', 'expired', 'invalid'])
        .notNullable()
      table.enum('method', ['qr', 'code']).notNullable()
      table.timestamp('created_at').notNullable()
      table.index(['reservation_id'])
      table.index(['created_at'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
