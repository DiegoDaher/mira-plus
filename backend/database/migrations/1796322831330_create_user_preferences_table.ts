import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * One row per user (user_id is the primary key).
 */
export default class extends BaseSchema {
  protected tableName = 'user_preferences'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.integer('user_id').unsigned().primary().references('users.id').onDelete('CASCADE')
      table.enum('preferred_language', ['es', 'en']).notNullable().defaultTo('es')
      table.string('preferred_classification', 10).nullable()
      table.boolean('notify_releases').notNullable().defaultTo(true)
      table.boolean('notify_events').notNullable().defaultTo(true)

      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
