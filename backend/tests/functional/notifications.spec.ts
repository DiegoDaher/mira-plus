import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import { DateTime } from 'luxon'
import Cinema from '#models/cinema'
import Event from '#models/event'
import Movie from '#models/movie'
import Notification from '#models/notification'
import Room from '#models/room'
import Seat from '#models/seat'
import Showtime from '#models/showtime'
import User from '#models/user'

/**
 * Requirement 16. Requires `node ace migration:run && node ace db:seed`.
 * Accounts use @notifications.test and are removed afterwards (their notices cascade);
 * the movies, events and showtimes created here are deleted too.
 */
async function newSession(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `avisos-${Date.now()}-${Math.round(Math.random() * 1e6)}@notifications.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Avisos Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

async function adminToken(client: ApiClient) {
  const response = await client
    .post('/api/v1/auth/login')
    .json({ email: 'admin@miraplus.test', password: 'Admin123!' })
  return response.body().data.token.value as string
}

test.group('Notifications', (group) => {
  const movies: number[] = []
  const events: number[] = []
  const showtimes: number[] = []

  group.teardown(async () => {
    await User.query().where('email', 'like', '%@notifications.test').delete()
    if (showtimes.length) await Showtime.query().whereIn('id', showtimes).delete()
    if (events.length) await Event.query().whereIn('id', events).delete()
    if (movies.length) await Movie.query().whereIn('id', movies).delete()
    // The seeded users got these notices too.
    if (movies.length) {
      await Notification.query().where('type', 'release').whereIn('ref_id', movies).delete()
    }
    if (events.length) {
      await Notification.query().where('type', 'event').whereIn('ref_id', events).delete()
    }
  })

  async function createEvent(client: ApiClient, admin: string) {
    const cinema = await Cinema.query().orderBy('id').firstOrFail()
    const response = await client
      .post('/api/v1/events')
      .bearerToken(admin)
      .json({
        cinemaId: cinema.id,
        title: `Maratón de avisos ${Date.now()}`,
        type: 'marathon',
        description: 'Evento creado por la prueba de avisos.',
        startsAt: DateTime.now().plus({ days: 3 }).toISO(),
      })
    response.assertStatus(201)
    events.push(response.body().data.id)
    return response.body().data.id as number
  }

  test('a new event becomes a notice for users with notifyEvents on', async ({
    client,
    assert,
  }) => {
    const token = await newSession(client)
    const eventId = await createEvent(client, await adminToken(client))

    const response = await client.get('/api/v1/notifications').bearerToken(token)

    response.assertStatus(200)
    const notice = response.body().data.find((n: { refId: number }) => n.refId === eventId)
    assert.equal(notice.type, 'event')
    assert.match(notice.title, /^Maratón: /)
    assert.equal(notice.link, `/eventos/${eventId}`)
    assert.isNull(notice.readAt)
    assert.properties(response.body().meta, ['total', 'currentPage'])
  })

  test('users who turned events off get nothing, and old ones are hidden', async ({
    client,
    assert,
  }) => {
    const token = await newSession(client)
    const admin = await adminToken(client)
    const before = await createEvent(client, admin)

    await client
      .put('/api/v1/users/me/preferences')
      .bearerToken(token)
      .json({ notifyEvents: false })
    const after = await createEvent(client, admin)

    const response = await client.get('/api/v1/notifications').bearerToken(token)
    const refs = response.body().data.map((n: { refId: number }) => n.refId)
    assert.notInclude(refs, after)
    assert.notInclude(refs, before, 'a notice sent before is hidden too')
  })

  test('a new upcoming movie is announced once', async ({ client, assert }) => {
    const token = await newSession(client)
    const admin = await adminToken(client)
    const created = await client
      .post('/api/v1/movies')
      .bearerToken(admin)
      .json({
        title: `Estreno de avisos ${Date.now()}`,
        synopsis: 'Película creada por la prueba de avisos.',
        year: 2027,
        durationMin: 100,
        classification: 'A',
        rating: 7,
        isUpcoming: true,
        releaseDate: DateTime.now().plus({ days: 20 }).toISODate(),
      })
    created.assertStatus(201)
    const movieId = created.body().data.id
    movies.push(movieId)
    // Editing it again does not announce it twice.
    await client.patch(`/api/v1/movies/${movieId}`).bearerToken(admin).json({ isUpcoming: true })

    const response = await client.get('/api/v1/notifications').bearerToken(token)
    const notices = response.body().data.filter((n: { refId: number }) => n.refId === movieId)
    assert.lengthOf(notices, 1)
    assert.equal(notices[0].type, 'release')
    assert.equal(notices[0].link, `/estrenos/${movieId}`)
  })

  test('a reservation in the next 24 h brings a reminder', async ({ client, assert }) => {
    const token = await newSession(client)
    const movie = await Movie.query().where('is_upcoming', false).orderBy('id').firstOrFail()
    const room = await Room.query().orderBy('id', 'desc').firstOrFail()
    const showtime = await Showtime.create({
      movieId: movie.id,
      roomId: room.id,
      startsAt: DateTime.now().plus({ hours: 3 }).set({ second: 41, millisecond: 0 }),
      price: 80,
      language: 'sub',
    })
    showtimes.push(showtime.id)
    const seat = await Seat.query().where('room_id', room.id).orderBy('id').firstOrFail()
    const booked = await client
      .post('/api/v1/reservations')
      .bearerToken(token)
      .json({ showtimeId: showtime.id, seatIds: [seat.id] })
    booked.assertStatus(201)

    const first = await client.get('/api/v1/notifications').bearerToken(token)
    const again = await client.get('/api/v1/notifications').bearerToken(token)

    const reminders = again.body().data.filter((n: { type: string }) => n.type === 'reservation')
    assert.lengthOf(reminders, 1, 'reading twice does not repeat the reminder')
    assert.match(reminders[0].title, new RegExp(`^Tu función de ${movie.title} es (hoy|mañana)`))
    assert.equal(reminders[0].link, `/reservas/${booked.body().data.id}`)
    first.assertStatus(200)
  })

  test('unread count, read one, read all and ?unread=true', async ({ client, assert }) => {
    const token = await newSession(client)
    const admin = await adminToken(client)
    await createEvent(client, admin)
    await createEvent(client, admin)

    const count = await client.get('/api/v1/notifications/unread-count').bearerToken(token)
    const unread = count.body().data.unread as number
    assert.isAtLeast(unread, 2)

    const list = await client.get('/api/v1/notifications').bearerToken(token)
    const id = list.body().data[0].id
    const read = await client.patch(`/api/v1/notifications/${id}/read`).bearerToken(token)
    read.assertStatus(200)
    assert.isNotNull(read.body().data.readAt)

    const after = await client.get('/api/v1/notifications/unread-count').bearerToken(token)
    assert.equal(after.body().data.unread, unread - 1)

    const onlyUnread = await client
      .get('/api/v1/notifications')
      .qs({ unread: true })
      .bearerToken(token)
    assert.notInclude(
      onlyUnread.body().data.map((n: { id: number }) => n.id),
      id
    )

    const all = await client.patch('/api/v1/notifications/read-all').bearerToken(token)
    all.assertStatus(200)
    assert.equal(all.body().data.updated, unread - 1)
    const none = await client.get('/api/v1/notifications/unread-count').bearerToken(token)
    assert.equal(none.body().data.unread, 0)
  })

  test("someone else's notice: 403; missing: 404; without token: 401; bad page: 422", async ({
    client,
  }) => {
    const [owner, stranger] = [await newSession(client), await newSession(client)]
    await createEvent(client, await adminToken(client))
    const list = await client.get('/api/v1/notifications').bearerToken(owner)
    const id = list.body().data[0].id

    const read = await client.patch(`/api/v1/notifications/${id}/read`).bearerToken(stranger)
    read.assertStatus(403)
    const remove = await client.delete(`/api/v1/notifications/${id}`).bearerToken(stranger)
    remove.assertStatus(403)

    const missing = await client.patch('/api/v1/notifications/999999/read').bearerToken(owner)
    missing.assertStatus(404)

    const anonymous = await client.get('/api/v1/notifications')
    anonymous.assertStatus(401)

    const badPage = await client.get('/api/v1/notifications').qs({ page: 0 }).bearerToken(owner)
    badPage.assertStatus(422)

    const deleted = await client.delete(`/api/v1/notifications/${id}`).bearerToken(owner)
    deleted.assertStatus(204)
  })
})
