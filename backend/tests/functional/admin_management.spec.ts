import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import Showtime from '#models/showtime'
import User from '#models/user'

/**
 * Requirement 17: users, reservations, reviews and the overview of the admin panel.
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Accounts use the @admin-management.test domain and are removed afterwards.
 */
async function login(client: ApiClient, email: string, password: string) {
  const response = await client.post('/api/v1/auth/login').json({ email, password })
  return response.body().data.token.value as string
}

const adminToken = (client: ApiClient) => login(client, 'admin@miraplus.test', 'Admin123!')

async function newAccount(client: ApiClient, name = 'Gestión Demo') {
  const password = 'Secreta123!'
  const email = `mgmt-${Date.now()}-${Math.round(Math.random() * 1e6)}@admin-management.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: name, email, password, passwordConfirmation: password })
  const { user, token } = response.body().data
  return { id: user.id as number, email, token: token.value as string }
}

/** Awaits a request and returns only its HTTP status. */
async function statusOf(request: PromiseLike<{ status(): number }>) {
  const response = await request
  return response.status()
}

test.group('Admin · users, reservations, reviews and stats', (group) => {
  group.teardown(async () => {
    await User.query().where('email', 'like', '%@admin-management.test').delete()
  })

  test('every /admin listing needs a token (401) and the admin role (403)', async ({
    client,
    assert,
  }) => {
    const { token } = await newAccount(client)
    for (const path of ['users', 'reservations', 'reviews', 'stats']) {
      assert.equal(await statusOf(client.get(`/api/v1/admin/${path}`)), 401, path)
      assert.equal(
        await statusOf(client.get(`/api/v1/admin/${path}`).bearerToken(token)),
        403,
        path
      )
    }
  })

  test('lists and searches users with their activity counters', async ({ client, assert }) => {
    const admin = await adminToken(client)
    const account = await newAccount(client, 'Persona Buscable')

    const response = await client
      .get('/api/v1/admin/users')
      .qs({ q: account.email })
      .bearerToken(admin)
    response.assertStatus(200)
    const [user] = response.body().data
    assert.equal(user.email, account.email)
    assert.equal(user.role, 'user')
    assert.properties(user, ['reservationsCount', 'reviewsCount', 'lastLoginAt', 'createdAt'])
    assert.notProperty(user, 'password')

    const admins = await client.get('/api/v1/admin/users').qs({ role: 'admin' }).bearerToken(admin)
    for (const row of admins.body().data) assert.equal(row.role, 'admin')
  })

  test('promotes and demotes a user; an admin cannot change their own role (422)', async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)
    const account = await newAccount(client)

    const promoted = await client
      .patch(`/api/v1/admin/users/${account.id}/role`)
      .bearerToken(admin)
      .json({ role: 'admin' })
    promoted.assertStatus(200)
    assert.equal(promoted.body().data.role, 'admin')
    // The promoted account can now open the panel.
    assert.equal(await statusOf(client.get('/api/v1/admin/stats').bearerToken(account.token)), 200)

    const me = await User.findByOrFail('email', 'admin@miraplus.test')
    const self = await client
      .patch(`/api/v1/admin/users/${me.id}/role`)
      .bearerToken(admin)
      .json({ role: 'user' })
    self.assertStatus(422)
    assert.equal(self.body().errors[0].field, 'role')

    const bad = await client
      .patch(`/api/v1/admin/users/${account.id}/role`)
      .bearerToken(admin)
      .json({ role: 'superadmin' })
    bad.assertStatus(422)

    const demoted = await client
      .patch(`/api/v1/admin/users/${account.id}/role`)
      .bearerToken(admin)
      .json({ role: 'user' })
    assert.equal(demoted.body().data.role, 'user')
  })

  test("lists every reservation by code or email and cancels someone else's", async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)
    const buyer = await newAccount(client)
    const showtime = await Showtime.query().orderBy('starts_at', 'desc').firstOrFail()
    const seatMap = await client.get(`/api/v1/showtimes/${showtime.id}/seats`)
    const free = seatMap
      .body()
      .data.seats.filter((s: { status: string }) => s.status === 'available')
      .at(-1)
    const booked = await client
      .post('/api/v1/reservations')
      .bearerToken(buyer.token)
      .json({ showtimeId: showtime.id, seatIds: [free.id] })
    booked.assertStatus(201)
    const { id, code } = booked.body().data

    const byEmail = await client
      .get('/api/v1/admin/reservations')
      .qs({ q: buyer.email })
      .bearerToken(admin)
    byEmail.assertStatus(200)
    assert.lengthOf(byEmail.body().data, 1)
    assert.equal(byEmail.body().data[0].user.email, buyer.email)
    assert.equal(byEmail.body().data[0].showtime.room.cinema.id !== undefined, true)

    const byCode = await client
      .get('/api/v1/admin/reservations')
      .qs({ q: code.toLowerCase(), status: 'confirmed' })
      .bearerToken(admin)
    assert.equal(byCode.body().data[0].id, id)

    // The user route stays owner-only; the admin route can cancel it.
    assert.equal(
      await statusOf(client.patch(`/api/v1/reservations/${id}/cancel`).bearerToken(admin)),
      403
    )
    const cancelled = await client
      .patch(`/api/v1/admin/reservations/${id}/cancel`)
      .bearerToken(admin)
    cancelled.assertStatus(200)
    assert.equal(cancelled.body().data.status, 'cancelled')
    assert.equal(
      await statusOf(client.patch(`/api/v1/admin/reservations/${id}/cancel`).bearerToken(admin)),
      409
    )
  })

  test('moderation list of reviews includes the author email; the admin deletes it', async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)
    const author = await newAccount(client)
    const movies = await client.get('/api/v1/movies').qs({ perPage: 50 })
    const reviewed = await client.get('/api/v1/reviews').qs({ perPage: 50 })
    const taken = new Set(reviewed.body().data.map((r: { movie: { id: number } }) => r.movie.id))
    const movie =
      movies.body().data.find((m: { id: number }) => !taken.has(m.id)) ?? movies.body().data[0]

    const created = await client
      .post('/api/v1/reviews')
      .bearerToken(author.token)
      .json({ movieId: movie.id, rating: 1, comment: 'Comentario a moderar zqxw' })
    created.assertStatus(201)

    const list = await client
      .get('/api/v1/admin/reviews')
      .qs({ q: 'moderar zqxw', rating: 1 })
      .bearerToken(admin)
    list.assertStatus(200)
    assert.lengthOf(list.body().data, 1)
    assert.equal(list.body().data[0].user.email, author.email)

    const deleted = await client
      .delete(`/api/v1/reviews/${created.body().data.id}`)
      .bearerToken(admin)
    deleted.assertStatus(204)
  })

  test('the overview has totals, today, occupancy, 7 days of sales and top movies', async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)
    const response = await client.get('/api/v1/admin/stats').bearerToken(admin)

    response.assertStatus(200)
    const { data } = response.body()
    assert.properties(data.totals, ['movies', 'cinemas', 'rooms', 'users', 'upcomingShowtimes'])
    assert.isAbove(data.totals.movies, 0)
    assert.properties(data.today, ['showtimes', 'reservations', 'revenue'])
    assert.isAtLeast(data.occupancy.rate, 0)
    assert.isAtMost(data.occupancy.rate, 1)
    assert.lengthOf(data.salesByDay, 7)
    assert.isArray(data.topMovies)
  })
})
