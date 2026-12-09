import { test } from '@japa/runner'
import Cinema from '#models/cinema'

/**
 * Requirement 13. Requires `node ace migration:run && node ace db:seed` beforehand.
 */
test.group('Cinemas', () => {
  test('lists cinemas with their rooms and how many there are', async ({ client, assert }) => {
    const response = await client.get('/api/v1/cinemas')

    response.assertStatus(200)
    const cinemas = response.body().data
    assert.isAtLeast(cinemas.length, 3)
    const centro = cinemas.find((c: { slug: string }) => c.slug === 'mira-centro')
    assert.properties(centro, ['id', 'name', 'address', 'city', 'roomsCount', 'rooms'])
    assert.equal(centro.roomsCount, centro.rooms.length)
    assert.isAtLeast(centro.roomsCount, 2)
    assert.properties(centro.rooms[0], ['id', 'name', 'format'])
    assert.notProperty(centro.rooms[0], 'cinemaId')
  })

  test('filters by city', async ({ client, assert }) => {
    const durango = await client.get('/api/v1/cinemas').qs({ city: 'Durango' })
    durango.assertStatus(200)
    assert.isAtLeast(durango.body().data.length, 3)

    const none = await client.get('/api/v1/cinemas').qs({ city: 'Ciudad Inexistente' })
    none.assertStatus(200)
    assert.lengthOf(none.body().data, 0)
  })

  test('rejects an invalid city filter (422)', async ({ client }) => {
    const response = await client.get('/api/v1/cinemas').qs({ city: 'a' })
    response.assertStatus(422)
  })

  test('shows a cinema with the capacity of each room by seat type', async ({ client, assert }) => {
    const cinema = await Cinema.findByOrFail('slug', 'mira-centro')
    const response = await client.get(`/api/v1/cinemas/${cinema.id}`)

    response.assertStatus(200)
    const { data } = response.body()
    assert.equal(data.slug, 'mira-centro')
    const room = data.rooms[0]
    assert.properties(room, ['name', 'format', 'seatsCount', 'vipSeats', 'accessibleSeats'])
    assert.isAbove(room.seatsCount, room.vipSeats + room.accessibleSeats)
    assert.isAbove(room.vipSeats, 0)
  })

  test('an unknown cinema is a 404', async ({ client }) => {
    const response = await client.get('/api/v1/cinemas/999999')
    response.assertStatus(404)
  })
})
