import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Favorite movies per user. The composite primary key makes a duplicate
 * favorite impossible even under concurrent requests (→ 409).
 */
export default class extends BaseSchema {
  protected tableName = 'favorites'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.integer('user_id').unsigned().notNullable().references('users.id').onDelete('CASCADE')
      table.integer('movie_id').unsigned().notNullable().references('movies.id').onDelete('CASCADE')
      table.timestamp('created_at').notNullable()
      table.primary(['user_id', 'movie_id'])
      table.index(['movie_id'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
