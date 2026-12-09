import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Último acceso: se actualiza en cada login (y al registrarse).
 * La respuesta de login devuelve el valor anterior como `previousLoginAt`.
 */
export default class extends BaseSchema {
  protected tableName = 'users'

  async up() {
    this.schema.alterTable(this.tableName, (table) => {
      table.timestamp('last_login_at').nullable().after('role')
    })
  }

  async down() {
    this.schema.alterTable(this.tableName, (table) => {
      table.dropColumn('last_login_at')
    })
  }
}
