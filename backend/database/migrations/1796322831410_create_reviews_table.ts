import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * One review per user and movie (unique index → 409 on a second one).
 * The rating range (1–5) is enforced by the VineJS validator.
 */
export default class extends BaseSchema {
  protected tableName = 'reviews'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('users.id').onDelete('CASCADE')
      table.integer('movie_id').unsigned().notNullable().references('movies.id').onDelete('CASCADE')
      table.tinyint('rating').unsigned().notNullable()
      table.text('comment').notNullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      table.unique(['user_id', 'movie_id'])
      table.index(['movie_id', 'created_at'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
