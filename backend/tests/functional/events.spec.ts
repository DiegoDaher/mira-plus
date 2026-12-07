import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import Event from '#models/event'
import Cinema from '#models/cinema'
import Movie from '#models/movie'

/**
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Events created here have titles starting with "Test evento" and are removed afterwards.
 */
async function tokenFor(client: ApiClient, email: string, password: string) {
  const response = await client.post('/api/v1/auth/login').json({ email, password })
  return response.body().data.token.value as string
}

const inDays = (days: number) => new Date(Date.now() + days * 86_400_000).toISOString()

async function validPayload() {
  const cinema = await Cinema.firstOrFail()
  const movies = await Movie.query().orderBy('id').limit(2)
  return {
    cinemaId: cinema.id,
    title: 'Test evento maratón',
    type: 'marathon',
    description: 'Evento creado por las pruebas funcionales.',
    startsAt: inDays(5),
    endsAt: inDays(5.5),
    price: 150.5,
    capacity: 80,
    movieIds: movies.map((m) => m.id).reverse(),
  }
}

test.group('Events', (group) => {
  group.teardown(async () => {
    await Event.query().where('title', 'like', 'Test evento%').delete()
  })

  test('lists upcoming events in chronological order with their cinema', async ({
    client,
    assert,
  }) => {
    const response = await client.get('/api/v1/events')

    response.assertStatus(200)
    const events = response.body().data
    assert.isAtLeast(events.length, 4)
    assert.properties(events[0], ['id', 'title', 'type', 'startsAt', 'cinema', 'moviesCount'])
    const starts = events.map((e: { startsAt: string }) => Date.parse(e.startsAt))
    assert.deepEqual(
      starts,
      [...starts].sort((a, b) => a - b)
    )
    for (const event of events) {
      assert.isAtLeast(Date.parse(event.endsAt ?? event.startsAt), Date.now() - 60_000)
    }
  })

  test('seed covers every event type', async ({ client, assert }) => {
    for (const type of ['festival', 'premiere', 'marathon', 'special_screening']) {
      const response = await client.get('/api/v1/events').qs({ type })
      response.assertStatus(200)
      assert.isAtLeast(response.body().data.length, 1, type)
      for (const event of response.body().data) assert.equal(event.type, type)
    }
  })

  test('filters by cinema slug', async ({ client, assert }) => {
    const response = await client.get('/api/v1/events').qs({ cinema: 'mira-centro' })

    response.assertStatus(200)
    for (const event of response.body().data) assert.equal(event.cinema.slug, 'mira-centro')
  })

  test('an unknown type returns 422', async ({ client, assert }) => {
    const response = await client.get('/api/v1/events').qs({ type: 'concierto' })

    response.assertStatus(422)
    assert.equal(response.body().errors[0].field, 'type')
  })

  test('detail includes the movies in screening order', async ({ client, assert }) => {
    const marathon = await Event.findByOrFail('slug', 'maraton-nolan')
    const response = await client.get(`/api/v1/events/${marathon.id}`)

    response.assertStatus(200)
    const titles = response.body().data.movies.map((m: { title: string }) => m.title)
    assert.deepEqual(titles, ['The Dark Knight', 'Interstellar', 'Oppenheimer'])
  })

  test('unknown event returns 404', async ({ client }) => {
    const response = await client.get('/api/v1/events/999999')
    response.assertStatus(404)
  })

  test('lists cinemas', async ({ client, assert }) => {
    const response = await client.get('/api/v1/cinemas')
    response.assertStatus(200)
    assert.isAtLeast(response.body().data.length, 3)
  })

  test('creating an event requires a token (401)', async ({ client }) => {
    const response = await client.post('/api/v1/events').json(await validPayload())
    response.assertStatus(401)
  })

  test('a regular user cannot create events (403)', async ({ client }) => {
    const token = await tokenFor(client, 'user@miraplus.test', 'User123!')
    const response = await client
      .post('/api/v1/events')
      .bearerToken(token)
      .json(await validPayload())

    response.assertStatus(403)
    response.assertBodyContains({ message: 'No tienes permisos para realizar esta acción' })
  })

  test('admin validation: endsAt before startsAt and unknown movie', async ({ client, assert }) => {
    const token = await tokenFor(client, 'admin@miraplus.test', 'Admin123!')
    const payload = await validPayload()

    const badDates = await client
      .post('/api/v1/events')
      .bearerToken(token)
      .json({ ...payload, endsAt: inDays(4) })
    badDates.assertStatus(422)
    assert.equal(badDates.body().errors[0].field, 'endsAt')

    const badMovie = await client
      .post('/api/v1/events')
      .bearerToken(token)
      .json({ ...payload, movieIds: [999999] })
    badMovie.assertStatus(422)
    assert.equal(badMovie.body().errors[0].field, 'movieIds.0')
  })

  test('admin can create, update and delete an event', async ({ client, assert }) => {
    const token = await tokenFor(client, 'admin@miraplus.test', 'Admin123!')
    const payload = await validPayload()

    const created = await client.post('/api/v1/events').bearerToken(token).json(payload)
    created.assertStatus(201)
    const event = created.body().data
    assert.equal(event.slug, 'test-evento-maraton')
    assert.equal(event.price, 150.5)
    assert.deepEqual(
      event.movies.map((m: { id: number }) => m.id),
      payload.movieIds,
      'movieIds order becomes the screening order'
    )

    const again = await client.post('/api/v1/events').bearerToken(token).json(payload)
    assert.equal(again.body().data.slug, 'test-evento-maraton-2')

    const updated = await client
      .patch(`/api/v1/events/${event.id}`)
      .bearerToken(token)
      .json({ title: 'Test evento renombrado', capacity: null })
    updated.assertStatus(200)
    assert.equal(updated.body().data.title, 'Test evento renombrado')
    assert.isNull(updated.body().data.capacity)
    assert.lengthOf(updated.body().data.movies, 2, 'omitted movieIds keep the list')

    const deleted = await client.delete(`/api/v1/events/${event.id}`).bearerToken(token)
    deleted.assertStatus(204)
    const gone = await client.get(`/api/v1/events/${event.id}`)
    gone.assertStatus(404)
  })
})
