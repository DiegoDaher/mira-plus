import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  protected tableName = 'events'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table
        .integer('cinema_id')
        .unsigned()
        .notNullable()
        .references('cinemas.id')
        .onDelete('CASCADE')
      table.string('title', 150).notNullable()
      table.string('slug', 170).notNullable().unique()
      table
        .enum('type', ['festival', 'premiere', 'marathon', 'special_screening'])
        .notNullable()
        .index()
      table.text('description').notNullable()
      table.string('poster_url', 500).nullable()
      table.dateTime('starts_at').notNullable().index()
      table.dateTime('ends_at').nullable()
      table.decimal('price', 8, 2).unsigned().nullable()
      table.integer('capacity').unsigned().nullable()

      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
