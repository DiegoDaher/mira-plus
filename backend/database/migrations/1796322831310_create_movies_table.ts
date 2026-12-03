import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  protected tableName = 'movies'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.string('title', 150).notNullable()
      table.string('slug', 160).notNullable().unique()
      table.text('synopsis').notNullable()
      table.smallint('year').unsigned().notNullable().index()
      table.smallint('duration_min').unsigned().notNullable()
      table.string('classification', 10).nullable()
      table.decimal('rating', 3, 1).unsigned().nullable()
      table.string('poster_url', 500).nullable()
      table.string('backdrop_url', 500).nullable()
      table.date('release_date').nullable()
      table.boolean('is_upcoming').notNullable().defaultTo(false).index()

      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
