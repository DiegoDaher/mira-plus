import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Physical seats of a room (row letter + number). The type changes the price
 * (VIP) or marks wheelchair spaces (accessible).
 */
export default class extends BaseSchema {
  protected tableName = 'seats'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id')
      table.integer('room_id').unsigned().notNullable().references('rooms.id').onDelete('CASCADE')
      table.string('row', 1).notNullable()
      table.tinyint('number').unsigned().notNullable()
      table.enum('type', ['standard', 'vip', 'accessible']).notNullable().defaultTo('standard')
      table.unique(['room_id', 'row', 'number'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
