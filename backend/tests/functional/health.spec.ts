import { test } from '@japa/runner'

test.group('Health', () => {
  test('GET /api/v1/health reports app and database up', async ({ client }) => {
    const response = await client.get('/api/v1/health')

    response.assertStatus(200)
    response.assertBodyContains({ status: 'ok', db: 'up' })
  })

  test('unknown route returns the standard error shape', async ({ client }) => {
    const response = await client.get('/api/v1/nope')

    response.assertStatus(404)
    response.assertBodyContains({ message: 'Ruta no encontrada', errors: [] })
  })
})
