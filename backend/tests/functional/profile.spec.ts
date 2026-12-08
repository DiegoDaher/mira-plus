import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import User from '#models/user'
import Genre from '#models/genre'

/**
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Accounts use the @profile.test domain and are removed afterwards.
 */
async function newSession(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `profile-${Date.now()}-${Math.round(Math.random() * 1e6)}@profile.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Perfil Demo', email, password, passwordConfirmation: password })
  return { email, password, token: response.body().data.token.value as string }
}

test.group('Profile', (group) => {
  group.teardown(async () => {
    await User.query().where('email', 'like', '%@profile.test').delete()
  })

  test('users/me requires a token', async ({ client }) => {
    const response = await client.get('/api/v1/users/me')
    response.assertStatus(401)
  })

  test('users/me returns the account with default preferences', async ({ client, assert }) => {
    const { email, token } = await newSession(client)
    const response = await client.get('/api/v1/users/me').bearerToken(token)

    response.assertStatus(200)
    const { data } = response.body()
    assert.equal(data.email, email)
    assert.notProperty(data, 'password')
    assert.deepInclude(data.preferences, {
      preferredLanguage: 'es',
      preferredClassification: null,
      notifyReleases: true,
      notifyEvents: true,
      favoriteGenres: [],
    })
  })

  test('seeded users also have preferences', async ({ client, assert }) => {
    const login = await client
      .post('/api/v1/auth/login')
      .json({ email: 'user@miraplus.test', password: 'User123!' })
    const response = await client.get('/api/v1/users/me').bearerToken(login.body().data.token.value)

    response.assertStatus(200)
    assert.property(response.body().data, 'preferences')
  })

  test('PATCH users/me updates the name', async ({ client, assert }) => {
    const { token } = await newSession(client)
    const response = await client
      .patch('/api/v1/users/me')
      .bearerToken(token)
      .json({ fullName: 'Nombre Nuevo', avatarUrl: 'https://example.com/a.png' })

    response.assertStatus(200)
    assert.equal(response.body().data.fullName, 'Nombre Nuevo')
    assert.equal(response.body().data.avatarUrl, 'https://example.com/a.png')
  })

  test('PUT preferences saves flags and favorite genres', async ({ client, assert }) => {
    const { token } = await newSession(client)
    const genres = await Genre.query().orderBy('id').limit(2)

    const response = await client
      .put('/api/v1/users/me/preferences')
      .bearerToken(token)
      .json({
        preferredLanguage: 'en',
        preferredClassification: 'B15',
        notifyEvents: false,
        favoriteGenreIds: genres.map((g) => g.id),
      })

    response.assertStatus(200)
    const prefs = response.body().data.preferences
    assert.equal(prefs.preferredLanguage, 'en')
    assert.equal(prefs.preferredClassification, 'B15')
    assert.isFalse(prefs.notifyEvents)
    assert.isTrue(prefs.notifyReleases, 'omitted fields keep their value')
    assert.sameMembers(
      prefs.favoriteGenres.map((g: { id: number }) => g.id),
      genres.map((g) => g.id)
    )

    const again = await client
      .put('/api/v1/users/me/preferences')
      .bearerToken(token)
      .json({ favoriteGenreIds: [] })
    assert.lengthOf(again.body().data.preferences.favoriteGenres, 0)
  })

  test('PUT preferences rejects unknown values with 422', async ({ client, assert }) => {
    const { token } = await newSession(client)
    const response = await client
      .put('/api/v1/users/me/preferences')
      .bearerToken(token)
      .json({ preferredLanguage: 'fr', favoriteGenreIds: [999999] })

    response.assertStatus(422)
    const fields = response.body().errors.map((e: { field: string }) => e.field)
    assert.include(fields, 'preferredLanguage')
    assert.include(fields, 'favoriteGenreIds.0')
  })

  test('password change checks the current password', async ({ client, assert }) => {
    const { token } = await newSession(client)
    const response = await client
      .patch('/api/v1/users/me/password')
      .bearerToken(token)
      .json({ currentPassword: 'mala', password: 'Nueva1234!', passwordConfirmation: 'Nueva1234!' })

    response.assertStatus(422)
    assert.equal(response.body().errors[0].field, 'currentPassword')
  })

  test('password change works and closes other sessions', async ({ client }) => {
    const { email, password, token } = await newSession(client)
    const other = await client.post('/api/v1/auth/login').json({ email, password })
    const otherToken = other.body().data.token.value as string

    const change = await client.patch('/api/v1/users/me/password').bearerToken(token).json({
      currentPassword: password,
      password: 'Nueva1234!',
      passwordConfirmation: 'Nueva1234!',
    })
    change.assertStatus(204)

    const current = await client.get('/api/v1/users/me').bearerToken(token)
    current.assertStatus(200)

    const closed = await client.get('/api/v1/users/me').bearerToken(otherToken)
    closed.assertStatus(401)

    const relogin = await client.post('/api/v1/auth/login').json({ email, password: 'Nueva1234!' })
    relogin.assertStatus(200)
  })
})
