import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Reservation from '#models/reservation'
import Room from '#models/room'
import Seat from '#models/seat'
import Showtime from '#models/showtime'
import TicketScan from '#models/ticket_scan'
import User from '#models/user'

/**
 * PLUS · boleto digital con QR. Requires `node ace migration:run && node ace db:seed`.
 * Each test books its own showtime (created here, with odd seconds so it never clashes
 * with the seeded ones). Accounts use @tickets.test and are removed afterwards; their
 * reservations and scans cascade.
 */
async function newSession(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `qr-${Date.now()}-${Math.round(Math.random() * 1e6)}@tickets.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Boleto Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

async function adminToken(client: ApiClient) {
  const response = await client
    .post('/api/v1/auth/login')
    .json({ email: 'admin@miraplus.test', password: 'Admin123!' })
  return response.body().data.token.value as string
}

const TOKEN = /^MP1\.\d+\.MP-[A-Z0-9]{5}\.[A-Za-z0-9_-]{43}$/

test.group('PLUS · boleto digital con QR', (group) => {
  const created: number[] = []
  let offset = 0

  group.teardown(async () => {
    await User.query().where('email', 'like', '%@tickets.test').delete()
    if (created.length > 0) await Showtime.query().whereIn('id', created).delete()
  })

  /** A showtime `minutes` from now (negative = already started). */
  async function showtimeIn(minutes: number) {
    const movie = await Movie.query().where('is_upcoming', false).orderBy('id').firstOrFail()
    const room = await Room.query().orderBy('id', 'desc').firstOrFail()
    offset += 1
    const showtime = await Showtime.create({
      movieId: movie.id,
      roomId: room.id,
      startsAt: DateTime.now()
        .plus({ minutes })
        .set({ second: 7 + offset, millisecond: 0 }),
      price: 80,
      language: 'sub',
    })
    created.push(showtime.id)
    return showtime
  }

  /** Books one seat of a showtime that starts in `minutes` and returns its id and QR. */
  async function booked(client: ApiClient, minutes = 30) {
    const token = await newSession(client)
    const showtime = await showtimeIn(minutes)
    const seat = await Seat.query().where('room_id', showtime.roomId).orderBy('id').firstOrFail()
    const reservation = await client
      .post('/api/v1/reservations')
      .bearerToken(token)
      .json({ showtimeId: showtime.id, seatIds: [seat.id] })
    reservation.assertStatus(201)
    const id = reservation.body().data.id as number
    const ticket = await client.get(`/api/v1/reservations/${id}/ticket`).bearerToken(token)
    ticket.assertStatus(200)
    return {
      token,
      id,
      showtime,
      code: reservation.body().data.code as string,
      qr: ticket.body().data.ticket.qrToken as string,
    }
  }

  test('the owner gets a signed QR; others get 403 and guests 401', async ({ client, assert }) => {
    const { id, qr } = await booked(client)
    assert.match(qr, TOKEN)
    assert.include(qr, `.${id}.`)

    const stranger = await newSession(client)
    const other = await client.get(`/api/v1/reservations/${id}/ticket`).bearerToken(stranger)
    other.assertStatus(403)

    const anonymous = await client.get(`/api/v1/reservations/${id}/ticket`)
    anonymous.assertStatus(401)
  })

  test('the wallet lists the tickets that can still be used, with their QR', async ({
    client,
    assert,
  }) => {
    const { token, id } = await booked(client)
    const response = await client.get('/api/v1/reservations/me/tickets').bearerToken(token)

    response.assertStatus(200)
    const [ticket] = response.body().data
    assert.equal(ticket.id, id)
    assert.match(ticket.ticket.qrToken, TOKEN)
    assert.isBelow(
      DateTime.fromISO(ticket.ticket.validFrom).toMillis(),
      DateTime.fromISO(ticket.showtime.startsAt).toMillis()
    )
  })

  test('verify previews without recording anything', async ({ client, assert }) => {
    const admin = await adminToken(client)
    const { id, qr } = await booked(client)

    const response = await client
      .post('/api/v1/admin/tickets/verify')
      .bearerToken(admin)
      .json({ token: qr })

    response.assertStatus(200)
    assert.equal(response.body().data.result, 'valid')
    assert.equal(response.body().data.reservation.user.fullName, 'Boleto Demo')
    const reservation = await Reservation.findOrFail(id)
    assert.isNull(reservation.checkedInAt)
    assert.isNull(await TicketScan.findBy('reservation_id', id))
  })

  test('only admins validate tickets: 401 without token, 403 as user, 422 without input', async ({
    client,
  }) => {
    const { token, qr } = await booked(client)
    const anonymous = await client.post('/api/v1/admin/tickets/check-in').json({ token: qr })
    anonymous.assertStatus(401)

    const asUser = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(token)
      .json({ token: qr })
    asUser.assertStatus(403)

    const empty = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(await adminToken(client))
      .json({})
    empty.assertStatus(422)
  })

  test('a ticket enters once: 200, then 409 with when it entered', async ({ client, assert }) => {
    const admin = await adminToken(client)
    const { id, qr } = await booked(client)

    const first = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ token: qr })
    first.assertStatus(200)
    assert.equal(first.body().data.result, 'valid')
    assert.isNotNull(first.body().data.checkedInAt)

    const second = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ token: qr })
    second.assertStatus(409)
    assert.equal(second.body().errors[0].rule, 'already_used')
    assert.properties(second.body().errors[0].meta, ['checkedInAt', 'checkedInBy'])

    const scans = await TicketScan.query().where('reservation_id', id).orderBy('id')
    assert.deepEqual(
      scans.map((s) => s.result),
      ['valid', 'already_used']
    )
  })

  test('two doors scanning the same QR at once: one 200 and one 409', async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)
    const { id, qr } = await booked(client)
    const send = () =>
      client.post('/api/v1/admin/tickets/check-in').bearerToken(admin).json({ token: qr })

    const responses = await Promise.all([send(), send()])

    assert.deepEqual(responses.map((r) => r.status()).sort(), [200, 409])
    const valid = await TicketScan.query().where({ reservation_id: id, result: 'valid' })
    assert.lengthOf(valid, 1)
  })

  test('an edited QR is rejected (422) and still logged', async ({ client, assert }) => {
    const admin = await adminToken(client)
    const { id, qr, code } = await booked(client)
    const last = qr.at(-1) === 'A' ? 'B' : 'A'
    const forged = qr.slice(0, -1) + last
    const otherCode = qr.replace(code, code === 'MP-AAAAA' ? 'MP-BBBBB' : 'MP-AAAAA')

    for (const token of [forged, otherCode, 'MP1.no-es-un-boleto']) {
      const response = await client
        .post('/api/v1/admin/tickets/check-in')
        .bearerToken(admin)
        .json({ token })
      response.assertStatus(422)
      assert.equal(response.body().errors[0].rule, 'invalid')
    }
    const reservation = await Reservation.findOrFail(id)
    assert.isNull(reservation.checkedInAt)
  })

  test('the code can be typed by hand; an unknown code is 404', async ({ client, assert }) => {
    const admin = await adminToken(client)
    const { code } = await booked(client)

    const ok = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ code: code.toLowerCase() })
    ok.assertStatus(200)
    assert.equal(ok.body().data.reservation.code, code)

    const missing = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ code: 'MP-ZZZZZ' })
    if ((await Reservation.findBy('code', 'MP-ZZZZZ')) === null) missing.assertStatus(404)
  })

  test('outside its window: too early (422) and expired (422)', async ({ client, assert }) => {
    const admin = await adminToken(client)

    const early = await booked(client, 60 * 24 * 2)
    const tooEarly = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ token: early.qr })
    tooEarly.assertStatus(422)
    assert.equal(tooEarly.body().errors[0].rule, 'too_early')

    // Move a booked showtime 5 hours back: the movie already ended.
    const late = await booked(client)
    await late.showtime.merge({ startsAt: DateTime.now().minus({ hours: 5 }) }).save()
    const expired = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ token: late.qr })
    expired.assertStatus(422)
    assert.equal(expired.body().errors[0].rule, 'expired')
  })

  test('cancelled tickets do not enter, and an entered ticket cannot be cancelled', async ({
    client,
    assert,
  }) => {
    const admin = await adminToken(client)

    const cancelled = await booked(client)
    await client.patch(`/api/v1/reservations/${cancelled.id}/cancel`).bearerToken(cancelled.token)
    const door = await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ token: cancelled.qr })
    door.assertStatus(422)
    assert.equal(door.body().errors[0].rule, 'cancelled')
    const noTicket = await client
      .get(`/api/v1/reservations/${cancelled.id}/ticket`)
      .bearerToken(cancelled.token)
    noTicket.assertStatus(422)

    const entered = await booked(client)
    await client
      .post('/api/v1/admin/tickets/check-in')
      .bearerToken(admin)
      .json({ token: entered.qr })
    const cancel = await client
      .patch(`/api/v1/reservations/${entered.id}/cancel`)
      .bearerToken(entered.token)
    cancel.assertStatus(409)
  })

  test('attendance and the access log, for admins', async ({ client, assert }) => {
    const admin = await adminToken(client)
    const { qr, showtime } = await booked(client)
    await client.post('/api/v1/admin/tickets/check-in').bearerToken(admin).json({ token: qr })

    const today = showtime.startsAt.setZone('America/Mexico_City').toISODate()
    const attendance = await client
      .get('/api/v1/admin/tickets/attendance')
      .qs({ date: today })
      .bearerToken(admin)
    attendance.assertStatus(200)
    const row = attendance.body().data.find((s: { id: number }) => s.id === showtime.id)
    assert.equal(row.reservationsCount, 1)
    assert.equal(row.checkedInCount, 1)
    assert.equal(row.seatsSold, 1)
    assert.equal(row.seatsCheckedIn, 1)

    const log = await client
      .get('/api/v1/admin/ticket-scans')
      .qs({ showtimeId: showtime.id })
      .bearerToken(admin)
    log.assertStatus(200)
    const [scan] = log.body().data
    assert.equal(scan.result, 'valid')
    assert.equal(scan.method, 'qr')
    assert.equal(scan.scanner.fullName, 'Admin Mira+')
    assert.equal(scan.reservation.showtime.id, showtime.id)

    const badFilter = await client
      .get('/api/v1/admin/ticket-scans')
      .qs({ result: 'maybe' })
      .bearerToken(admin)
    badFilter.assertStatus(422)
  })
})
