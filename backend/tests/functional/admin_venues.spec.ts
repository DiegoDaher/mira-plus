import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import Cinema from '#models/cinema'
import Movie from '#models/movie'
import User from '#models/user'

/**
 * Requirement 17: cinemas, rooms (seat layout) and showtimes from the admin panel,
 * plus the deletion rule (409 while there are confirmed reservations for upcoming showtimes).
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Cinemas created here start with "Test admin" (rooms, seats and showtimes cascade).
 */
/** Awaits a request and returns only its HTTP status. */
async function statusOf(request: PromiseLike<{ status(): number }>) {
  const response = await request
  return response.status()
}

async function adminToken(client: ApiClient) {
  const response = await client
    .post('/api/v1/auth/login')
    .json({ email: 'admin@miraplus.test', password: 'Admin123!' })
  return response.body().data.token.value as string
}

async function userToken(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `ven-${Date.now()}-${Math.round(Math.random() * 1e6)}@admin-venues.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Sedes Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

/** A future instant at a round hour, `days` ahead. */
const at = (days: number, hour: number) => {
  const d = new Date(Date.now() + days * 86_400_000)
  d.setUTCHours(hour, 0, 0, 0)
  return d.toISOString()
}

async function newCinemaWithRoom(client: ApiClient, token: string, name: string) {
  const cinema = await client
    .post('/api/v1/cinemas')
    .bearerToken(token)
    .json({ name, address: 'Av. de las Pruebas 123', city: 'Durango' })
  const room = await client
    .post(`/api/v1/cinemas/${cinema.body().data.id}/rooms`)
    .bearerToken(token)
    .json({ name: 'Sala T', format: '2D', rows: 4, seatsPerRow: 6, vipRows: ['D'] })
  return { cinema: cinema.body().data, room: room.body().data }
}

test.group('Admin · cinemas, rooms and showtimes', (group) => {
  group.teardown(async () => {
    await Cinema.query().where('name', 'like', 'Test admin%').delete()
    await User.query().where('email', 'like', '%@admin-venues.test').delete()
  })

  test('only an admin can write cinemas (401/403)', async ({ client, assert }) => {
    const payload = { name: 'Test admin cine', address: 'Calle 1', city: 'Durango' }
    assert.equal(await statusOf(client.post('/api/v1/cinemas').json(payload)), 401)
    const token = await userToken(client)
    assert.equal(
      await statusOf(client.post('/api/v1/cinemas').bearerToken(token).json(payload)),
      403
    )
    assert.equal(await statusOf(client.get('/api/v1/admin/showtimes').bearerToken(token)), 403)
  })

  test('creates a cinema and a room with a generated seat layout', async ({ client, assert }) => {
    const token = await adminToken(client)
    const cinema = await client
      .post('/api/v1/cinemas')
      .bearerToken(token)
      .json({ name: 'Test admin Cine Norte', address: 'Av. Norte 45', city: 'Durango' })
    cinema.assertStatus(201)
    assert.equal(cinema.body().data.slug, 'test-admin-cine-norte')

    const room = await client
      .post(`/api/v1/cinemas/${cinema.body().data.id}/rooms`)
      .bearerToken(token)
      .json({
        name: 'Sala 1',
        format: 'IMAX',
        rows: 5,
        seatsPerRow: 8,
        vipRows: ['d', 'E'],
        accessibleSeats: ['A1', 'A8'],
      })
    room.assertStatus(201)
    const data = room.body().data
    assert.equal(data.cinema.id, cinema.body().data.id)
    assert.lengthOf(data.seats, 40)
    assert.deepEqual(data.layout, {
      rows: 5,
      seatsPerRow: 8,
      vipRows: ['D', 'E'],
      accessibleSeats: ['A1', 'A8'],
    })

    const repeated = await client
      .post(`/api/v1/cinemas/${cinema.body().data.id}/rooms`)
      .bearerToken(token)
      .json({ name: 'Sala 1', format: '2D', rows: 2, seatsPerRow: 2 })
    repeated.assertStatus(409)

    const detail = await client.get(`/api/v1/cinemas/${cinema.body().data.id}`)
    assert.equal(detail.body().data.rooms[0].seatsCount, 40)
    assert.equal(detail.body().data.rooms[0].vipSeats, 16)
  })

  test('rejects a layout whose VIP rows or accessible seats do not exist (422)', async ({
    client,
    assert,
  }) => {
    const token = await adminToken(client)
    const { cinema } = await newCinemaWithRoom(client, token, 'Test admin Cine Layout')
    const response = await client
      .post(`/api/v1/cinemas/${cinema.id}/rooms`)
      .bearerToken(token)
      .json({ name: 'Sala X', format: '2D', rows: 3, seatsPerRow: 4, vipRows: ['H'] })
    response.assertStatus(422)
    assert.equal(response.body().errors[0].field, 'vipRows')

    const seats = await client
      .post(`/api/v1/cinemas/${cinema.id}/rooms`)
      .bearerToken(token)
      .json({ name: 'Sala Y', format: '2D', rows: 3, seatsPerRow: 4, accessibleSeats: ['A9'] })
    seats.assertStatus(422)
    assert.equal(seats.body().errors[0].field, 'accessibleSeats')
  })

  test('showtimes: create, overlap in the same room (422), admin list with reservations', async ({
    client,
    assert,
  }) => {
    const token = await adminToken(client)
    const { cinema, room } = await newCinemaWithRoom(client, token, 'Test admin Cine Horarios')
    const movie = await Movie.query().where('duration_min', '<', 180).firstOrFail()

    const first = await client
      .post('/api/v1/showtimes')
      .bearerToken(token)
      .json({ movieId: movie.id, roomId: room.id, startsAt: at(3, 18), price: 85, language: 'sub' })
    first.assertStatus(201)
    assert.equal(first.body().data.room.cinema.id, cinema.id)

    const overlap = await client
      .post('/api/v1/showtimes')
      .bearerToken(token)
      .json({ movieId: movie.id, roomId: room.id, startsAt: at(3, 19), price: 85, language: 'dub' })
    overlap.assertStatus(422)
    assert.equal(overlap.body().errors[0].field, 'startsAt')
    assert.equal(overlap.body().errors[0].rule, 'overlap')

    const past = await client
      .post('/api/v1/showtimes')
      .bearerToken(token)
      .json({
        movieId: movie.id,
        roomId: room.id,
        startsAt: at(-1, 18),
        price: 85,
        language: 'dub',
      })
    past.assertStatus(422)

    const later = await client
      .post('/api/v1/showtimes')
      .bearerToken(token)
      .json({ movieId: movie.id, roomId: room.id, startsAt: at(3, 23), price: 85, language: 'dub' })
    later.assertStatus(201)

    const list = await client
      .get('/api/v1/admin/showtimes')
      .qs({ cinemaId: cinema.id })
      .bearerToken(token)
    list.assertStatus(200)
    assert.lengthOf(list.body().data, 2)
    assert.equal(list.body().data[0].reservationsCount, 0)
    assert.properties(list.body().meta, ['total', 'currentPage'])
  })

  test('deletion rule: 409 with confirmed reservations, 204 once they are cancelled', async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)
    const { cinema, room } = await newCinemaWithRoom(client, admin, 'Test admin Cine Reservado')
    const movie = await Movie.query().where('duration_min', '<', 180).firstOrFail()
    const created = await client
      .post('/api/v1/showtimes')
      .bearerToken(admin)
      .json({
        movieId: movie.id,
        roomId: room.id,
        startsAt: at(4, 18),
        price: 90,
        language: 'dub',
      })
    const showtime = created.body().data

    const user = await userToken(client)
    const seatMap = await client.get(`/api/v1/showtimes/${showtime.id}/seats`)
    const reservation = await client
      .post('/api/v1/reservations')
      .bearerToken(user)
      .json({ showtimeId: showtime.id, seatIds: [seatMap.body().data.seats[0].id] })
    reservation.assertStatus(201)

    for (const path of [
      `/api/v1/showtimes/${showtime.id}`,
      `/api/v1/rooms/${room.id}`,
      `/api/v1/cinemas/${cinema.id}`,
    ]) {
      const response = await client.delete(path).bearerToken(admin)
      response.assertStatus(409)
      assert.equal(response.body().errors[0].meta.reservations, 1, path)
    }

    const moved = await client
      .patch(`/api/v1/showtimes/${showtime.id}`)
      .bearerToken(admin)
      .json({ startsAt: at(5, 18) })
    moved.assertStatus(409)
    const repriced = await client
      .patch(`/api/v1/showtimes/${showtime.id}`)
      .bearerToken(admin)
      .json({ price: 99 })
    repriced.assertStatus(200)
    assert.equal(repriced.body().data.price, 99)

    const layout = await client
      .put(`/api/v1/rooms/${room.id}/seats`)
      .bearerToken(admin)
      .json({ rows: 2, seatsPerRow: 2 })
    layout.assertStatus(409)

    await client
      .patch(`/api/v1/reservations/${reservation.body().data.id}/cancel`)
      .bearerToken(user)
    assert.equal(
      await statusOf(client.delete(`/api/v1/showtimes/${showtime.id}`).bearerToken(admin)),
      204
    )

    const regenerated = await client
      .put(`/api/v1/rooms/${room.id}/seats`)
      .bearerToken(admin)
      .json({ rows: 2, seatsPerRow: 3, accessibleSeats: ['B2'] })
    regenerated.assertStatus(200)
    assert.lengthOf(regenerated.body().data.seats, 6)

    assert.equal(
      await statusOf(client.delete(`/api/v1/cinemas/${cinema.id}`).bearerToken(admin)),
      204
    )
  })
})
