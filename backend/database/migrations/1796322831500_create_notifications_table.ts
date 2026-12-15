import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Requirement 16: avisos dentro de la app (estrenos, eventos y recordatorios de reservas).
 * unique(user_id, type, ref_id): the same release, event or reservation is announced once
 * per user, so creating notifications can be repeated safely (INSERT IGNORE).
 */
export default class extends BaseSchema {
  protected tableName = 'notifications'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('users.id').onDelete('CASCADE')
      table.enum('type', ['release', 'event', 'reservation']).notNullable()
      table.string('title', 150).notNullable()
      table.string('body', 500).notNullable()
      table.string('link', 255).nullable()
      table.integer('ref_id').unsigned().nullable()
      table.timestamp('read_at').nullable()
      table.timestamp('created_at').notNullable()
      table.unique(['user_id', 'type', 'ref_id'])
      table.index(['user_id', 'read_at'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
