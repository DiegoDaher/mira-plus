import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import { DateTime } from 'luxon'
import Room from '#models/room'
import Seat from '#models/seat'
import Showtime from '#models/showtime'
import User from '#models/user'

/**
 * Requirement 15. Requires `node ace migration:run && node ace db:seed` beforehand.
 * Accounts use the @reservations.test domain and are removed afterwards
 * (their reservations and held seats cascade).
 */
async function newSession(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `res-${Date.now()}-${Math.round(Math.random() * 1e6)}@reservations.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Reservas Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

async function adminToken(client: ApiClient) {
  const response = await client
    .post('/api/v1/auth/login')
    .json({ email: 'admin@miraplus.test', password: 'Admin123!' })
  return response.body().data.token.value as string
}

/** The last showtime of the seeded week: nobody else books it. */
async function freeShowtime() {
  return Showtime.query().orderBy('starts_at', 'desc').orderBy('id', 'desc').firstOrFail()
}

/** Awaits a request and returns only its HTTP status. */
async function statusOf(request: PromiseLike<{ status(): number }>) {
  const response = await request
  return response.status()
}

async function seat(roomId: number, row: string, number: number) {
  return Seat.query().where({ roomId, row, number }).firstOrFail()
}

test.group('Reservations', (group) => {
  const created: number[] = []

  group.teardown(async () => {
    await User.query().where('email', 'like', '%@reservations.test').delete()
    if (created.length > 0) await Showtime.query().whereIn('id', created).delete()
  })

  test('the seat map is public and prices each seat by type', async ({ client, assert }) => {
    const showtime = await freeShowtime()
    const response = await client.get(`/api/v1/showtimes/${showtime.id}/seats`)

    response.assertStatus(200)
    const { data } = response.body()
    assert.equal(data.showtime.id, showtime.id)
    assert.include(data.rows, 'A')
    assert.isAbove(data.columns, 0)
    assert.equal(data.prices.standard, showtime.price)
    assert.equal(data.prices.vip, showtime.price + 40)
    const vip = data.seats.find((s: { type: string }) => s.type === 'vip')
    assert.properties(vip, ['id', 'row', 'number', 'label', 'price', 'status'])
    assert.equal(vip.price, showtime.price + 40)
  })

  test('books seats in a transaction: 201, VIP total and a ticket code', async ({
    client,
    assert,
  }) => {
    const token = await newSession(client)
    const showtime = await freeShowtime()
    const a1 = await seat(showtime.roomId, 'C', 3)
    const vip = await seat(showtime.roomId, 'G', 3)

    const response = await client
      .post('/api/v1/reservations')
      .bearerToken(token)
      .json({ showtimeId: showtime.id, seatIds: [vip.id, a1.id] })

    response.assertStatus(201)
    const { data } = response.body()
    assert.match(data.code, /^MP-[A-HJ-NP-Z2-9]{5}$/)
    assert.equal(data.status, 'confirmed')
    assert.deepEqual(data.seats, ['C3', 'G3'])
    assert.equal(data.total, showtime.price * 2 + 40)
    const room = await Room.findOrFail(showtime.roomId)
    assert.equal(data.showtime.room.cinema.id, room.cinemaId)

    const map = await client.get(`/api/v1/showtimes/${showtime.id}/seats`)
    const seatStatus = (id: number) =>
      map.body().data.seats.find((s: { id: number }) => s.id === id).status
    assert.equal(seatStatus(a1.id), 'taken')
    assert.equal(seatStatus(vip.id), 'taken')
  })

  test('a seat that is already booked is a 409 that names it', async ({ client, assert }) => {
    const [first, second] = [await newSession(client), await newSession(client)]
    const showtime = await freeShowtime()
    const target = await seat(showtime.roomId, 'C', 5)
    const other = await seat(showtime.roomId, 'C', 6)

    const ok = await client
      .post('/api/v1/reservations')
      .bearerToken(first)
      .json({ showtimeId: showtime.id, seatIds: [target.id] })
    ok.assertStatus(201)

    const clash = await client
      .post('/api/v1/reservations')
      .bearerToken(second)
      .json({ showtimeId: showtime.id, seatIds: [other.id, target.id] })
    clash.assertStatus(409)
    assert.equal(clash.body().errors[0].message, 'C5')
    assert.equal(clash.body().errors[0].meta.seatId, target.id)

    // Nothing of the failed booking was kept: C6 is still free.
    const map = await client.get(`/api/v1/showtimes/${showtime.id}/seats`)
    const c6 = map.body().data.seats.find((s: { id: number }) => s.id === other.id)
    assert.equal(c6.status, 'available')
  })

  test('two simultaneous bookings of the same seat: one 201, one 409', async ({
    client,
    assert,
  }) => {
    const [first, second] = [await newSession(client), await newSession(client)]
    const showtime = await freeShowtime()
    const target = await seat(showtime.roomId, 'C', 8)

    const responses = await Promise.all(
      [first, second].map((token) =>
        client
          .post('/api/v1/reservations')
          .bearerToken(token)
          .json({ showtimeId: showtime.id, seatIds: [target.id] })
      )
    )
    assert.deepEqual(responses.map((r) => r.status()).sort(), [201, 409])
  })

  test('validates the request (401, 422)', async ({ client, assert }) => {
    const showtime = await freeShowtime()
    const own = await seat(showtime.roomId, 'D', 1)

    const anonymous = await client
      .post('/api/v1/reservations')
      .json({ showtimeId: showtime.id, seatIds: [own.id] })
    anonymous.assertStatus(401)

    const token = await newSession(client)
    const book = (payload: object) =>
      client.post('/api/v1/reservations').bearerToken(token).json(payload)

    const foreign = await Seat.query().whereNot('room_id', showtime.roomId).firstOrFail()
    assert.equal(await statusOf(book({ showtimeId: showtime.id, seatIds: [foreign.id] })), 422)
    assert.equal(await statusOf(book({ showtimeId: showtime.id, seatIds: [] })), 422)
    assert.equal(await statusOf(book({ showtimeId: showtime.id, seatIds: [own.id, own.id] })), 422)
    assert.equal(
      await statusOf(book({ showtimeId: showtime.id, seatIds: [1, 2, 3, 4, 5, 6, 7, 8, 9] })),
      422
    )
    assert.equal(await statusOf(book({ showtimeId: 999999, seatIds: [own.id] })), 422)

    const started = await Showtime.create({
      movieId: showtime.movieId,
      roomId: showtime.roomId,
      startsAt: DateTime.utc().minus({ minutes: 10 }).set({ second: 11, millisecond: 0 }),
      price: 75,
      language: 'sub',
    })
    created.push(started.id)
    assert.equal(await statusOf(book({ showtimeId: started.id, seatIds: [own.id] })), 422)
  })

  test('only the owner (or an admin) sees a reservation; "me" lists only mine', async ({
    client,
    assert,
  }) => {
    const [owner, stranger] = [await newSession(client), await newSession(client)]
    const showtime = await freeShowtime()
    const s = await seat(showtime.roomId, 'D', 3)
    const booked = await client
      .post('/api/v1/reservations')
      .bearerToken(owner)
      .json({ showtimeId: showtime.id, seatIds: [s.id] })
    const id = booked.body().data.id

    assert.equal(await statusOf(client.get(`/api/v1/reservations/${id}`).bearerToken(owner)), 200)
    assert.equal(
      await statusOf(client.get(`/api/v1/reservations/${id}`).bearerToken(stranger)),
      403
    )
    const admin = await adminToken(client)
    assert.equal(await statusOf(client.get(`/api/v1/reservations/${id}`).bearerToken(admin)), 200)
    assert.equal(await statusOf(client.get('/api/v1/reservations/999999').bearerToken(owner)), 404)

    const mine = await client.get('/api/v1/reservations/me').bearerToken(owner)
    mine.assertStatus(200)
    assert.deepEqual(
      mine.body().data.map((r: { id: number }) => r.id),
      [id]
    )
    const theirs = await client.get('/api/v1/reservations/me').bearerToken(stranger)
    assert.lengthOf(theirs.body().data, 0)
    assert.equal(
      await statusOf(
        client.get('/api/v1/reservations/me').qs({ scope: 'soon' }).bearerToken(owner)
      ),
      422
    )
  })

  test('cancelling frees the seats; cancelling twice is a 409', async ({ client, assert }) => {
    const [owner, other] = [await newSession(client), await newSession(client)]
    const showtime = await freeShowtime()
    const s = await seat(showtime.roomId, 'D', 6)
    const booked = await client
      .post('/api/v1/reservations')
      .bearerToken(owner)
      .json({ showtimeId: showtime.id, seatIds: [s.id] })
    const id = booked.body().data.id

    assert.equal(
      await statusOf(client.patch(`/api/v1/reservations/${id}/cancel`).bearerToken(other)),
      403
    )

    const cancelled = await client.patch(`/api/v1/reservations/${id}/cancel`).bearerToken(owner)
    cancelled.assertStatus(200)
    assert.equal(cancelled.body().data.status, 'cancelled')
    assert.deepEqual(cancelled.body().data.seats, ['D6'])
    assert.isNotNull(cancelled.body().data.cancelledAt)

    const again = await client.patch(`/api/v1/reservations/${id}/cancel`).bearerToken(owner)
    again.assertStatus(409)

    const rebook = await client
      .post('/api/v1/reservations')
      .bearerToken(other)
      .json({ showtimeId: showtime.id, seatIds: [s.id] })
    rebook.assertStatus(201)

    const upcoming = await client.get('/api/v1/reservations/me').bearerToken(owner)
    assert.lengthOf(upcoming.body().data, 0)
    const past = await client
      .get('/api/v1/reservations/me')
      .qs({ scope: 'past' })
      .bearerToken(owner)
    assert.equal(past.body().data[0].id, id)
  })
})
