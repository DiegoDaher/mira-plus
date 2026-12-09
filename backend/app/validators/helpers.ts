import type { Database } from '@adonisjs/lucid/database'

/**
 * For `vine.number().exists(existsIn('movies'))`: the id must be a row of `table`.
 */
export const existsIn = (table: string) => async (db: Database, value: number) => {
  const row = await db.from(table).where('id', value).first()
  return !!row
}
