import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * PLUS · boleto digital con QR: la entrada a la sala se registra una sola vez.
 * `checked_in_at` marca cuándo se validó el boleto y `checked_in_by` qué admin lo validó.
 */
export default class extends BaseSchema {
  protected tableName = 'reservations'

  async up() {
    this.schema.alterTable(this.tableName, (table) => {
      table.timestamp('checked_in_at').nullable().after('cancelled_at')
      table
        .integer('checked_in_by')
        .unsigned()
        .nullable()
        .references('users.id')
        .onDelete('SET NULL')
        .after('checked_in_at')
    })
  }

  async down() {
    this.schema.alterTable(this.tableName, (table) => {
      table.dropForeign(['checked_in_by'])
      table.dropColumn('checked_in_by')
      table.dropColumn('checked_in_at')
    })
  }
}
