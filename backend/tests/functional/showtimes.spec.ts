import { test } from '@japa/runner'
import { DateTime } from 'luxon'
import Cinema from '#models/cinema'
import Movie from '#models/movie'
import Room from '#models/room'
import Showtime, { CINEMA_ZONE } from '#models/showtime'

/**
 * Requirement 14. Requires `node ace migration:run && node ace db:seed` beforehand
 * (the showtime seeder covers today + 6 days).
 */
const localDay = (plusDays: number) =>
  DateTime.now().setZone(CINEMA_ZONE).plus({ days: plusDays }).toISODate()!

interface ShowtimeJson {
  id: number
  startsAt: string
  movie: { id: number }
  room: { cinema: { id: number } }
}

test.group('Showtimes', (group) => {
  let pastShowtimeId: number | undefined

  group.teardown(async () => {
    if (pastShowtimeId) await Showtime.query().where('id', pastShowtimeId).delete()
  })

  test('lists the showtimes of a movie on a local day, in order', async ({ client, assert }) => {
    const first = await Showtime.query()
      .where('starts_at', '>', DateTime.utc().toSQL()!)
      .firstOrFail()
    const date = localDay(1)

    const response = await client.get('/api/v1/showtimes').qs({ movieId: first.movieId, date })

    response.assertStatus(200)
    const showtimes: ShowtimeJson[] = response.body().data
    assert.isAtLeast(showtimes.length, 1)
    for (const s of showtimes) {
      assert.equal(s.movie.id, first.movieId)
      assert.equal(DateTime.fromISO(s.startsAt).setZone(CINEMA_ZONE).toISODate(), date)
    }
    const times = showtimes.map((s) => s.startsAt)
    assert.deepEqual(times, [...times].sort())
    assert.properties(showtimes[0], [
      'price',
      'language',
      'endsAt',
      'seatsTotal',
      'seatsAvailable',
      'room',
    ])
    assert.properties(showtimes[0].room.cinema, ['id', 'name', 'address'])
  })

  test('filters by cinema', async ({ client, assert }) => {
    const cinema = await Cinema.findByOrFail('slug', 'mira-centro')
    const response = await client
      .get('/api/v1/showtimes')
      .qs({ cinemaId: cinema.id, date: localDay(2) })

    response.assertStatus(200)
    const showtimes: ShowtimeJson[] = response.body().data
    assert.isAtLeast(showtimes.length, 1)
    assert.isTrue(showtimes.every((s) => s.room.cinema.id === cinema.id))
  })

  test('requires a movie or a cinema (422)', async ({ client, assert }) => {
    const response = await client.get('/api/v1/showtimes').qs({ date: localDay(1) })
    response.assertStatus(422)
    assert.equal(response.body().errors[0].field, 'movieId')
  })

  test('rejects past, far-away or malformed dates (422)', async ({ client }) => {
    const movie = await Movie.query().where('is_upcoming', false).firstOrFail()
    for (const date of [localDay(-1), localDay(15), '08/12/2026']) {
      const response = await client.get('/api/v1/showtimes').qs({ movieId: movie.id, date })
      response.assertStatus(422)
    }
  })

  test('never lists showtimes that already started', async ({ client, assert }) => {
    const movie = await Movie.query().where('is_upcoming', false).firstOrFail()
    const room = await Room.firstOrFail()
    const past = await Showtime.create({
      movieId: movie.id,
      roomId: room.id,
      startsAt: DateTime.utc().minus({ minutes: 30 }).set({ second: 7, millisecond: 0 }),
      price: 75,
      language: 'sub',
    })
    pastShowtimeId = past.id

    const response = await client.get('/api/v1/showtimes').qs({ movieId: movie.id })
    response.assertStatus(200)
    const ids = response.body().data.map((s: ShowtimeJson) => s.id)
    assert.notInclude(ids, past.id)
  })

  test('shows one showtime with its movie, room and cinema; 404 if unknown', async ({
    client,
    assert,
  }) => {
    const showtime = await Showtime.firstOrFail()
    const response = await client.get(`/api/v1/showtimes/${showtime.id}`)
    response.assertStatus(200)
    const { data } = response.body()
    assert.equal(data.id, showtime.id)
    assert.properties(data.movie, ['title', 'posterUrl', 'durationMin'])
    assert.properties(data.room, ['name', 'format', 'cinema'])

    const missing = await client.get('/api/v1/showtimes/999999')
    missing.assertStatus(404)
  })
})
