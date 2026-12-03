import env from '#start/env'
import { defineConfig } from '@adonisjs/lucid'

/**
 * MySQL 8.4 (Docker) authenticates with caching_sha2_password. Without SSL,
 * mysql2 must fetch the server's public key, which it refuses by default.
 * Allowed only outside production (the option is not in Lucid's typings).
 */
const mysql2DevOptions: Record<string, unknown> =
  env.get('NODE_ENV') === 'production' ? {} : { allowPublicKeyRetrieval: true }

const dbConfig = defineConfig({
  connection: 'mysql',
  connections: {
    mysql: {
      client: 'mysql2',
      connection: {
        host: env.get('DB_HOST'),
        port: env.get('DB_PORT'),
        user: env.get('DB_USER'),
        password: env.get('DB_PASSWORD'),
        database: env.get('DB_DATABASE'),
        ...mysql2DevOptions,
      },
      migrations: {
        naturalSort: true,
        paths: ['database/migrations'],
      },
    },
  },
})

export default dbConfig
