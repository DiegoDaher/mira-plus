import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  protected tableName = 'movie_genres'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.integer('movie_id').unsigned().notNullable().references('movies.id').onDelete('CASCADE')
      table.integer('genre_id').unsigned().notNullable().references('genres.id').onDelete('CASCADE')
      table.primary(['movie_id', 'genre_id'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
