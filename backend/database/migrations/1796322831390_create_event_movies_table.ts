import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Movies shown in an event. `position` keeps the order of a marathon/festival.
 */
export default class extends BaseSchema {
  protected tableName = 'event_movies'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.integer('event_id').unsigned().notNullable().references('events.id').onDelete('CASCADE')
      table.integer('movie_id').unsigned().notNullable().references('movies.id').onDelete('CASCADE')
      table.smallint('position').unsigned().notNullable().defaultTo(0)
      table.primary(['event_id', 'movie_id'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
