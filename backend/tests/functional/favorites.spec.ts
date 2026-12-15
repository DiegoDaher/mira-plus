import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import Movie from '#models/movie'
import User from '#models/user'

/**
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Accounts use the @favorites.test domain and are removed afterwards (favorites cascade).
 */
async function newSession(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `fav-${Date.now()}-${Math.round(Math.random() * 1e6)}@favorites.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Favoritos Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

test.group('Favorites', (group) => {
  group.teardown(async () => {
    await User.query().where('email', 'like', '%@favorites.test').delete()
  })

  test('favorites require a token', async ({ client }) => {
    const list = await client.get('/api/v1/favorites')
    const add = await client.post('/api/v1/favorites').json({ movieId: 1 })
    const remove = await client.delete('/api/v1/favorites/1')
    list.assertStatus(401)
    add.assertStatus(401)
    remove.assertStatus(401)
  })

  test('add → duplicate 409 → list → remove → 404', async ({ client, assert }) => {
    const token = await newSession(client)
    const movie = await Movie.findByOrFail('slug', 'coco')

    const created = await client
      .post('/api/v1/favorites')
      .bearerToken(token)
      .json({ movieId: movie.id })
    created.assertStatus(201)
    assert.equal(created.body().data.id, movie.id)
    assert.isArray(created.body().data.genres)

    const duplicate = await client
      .post('/api/v1/favorites')
      .bearerToken(token)
      .json({ movieId: movie.id })
    duplicate.assertStatus(409)
    duplicate.assertBodyContains({ message: 'Esta película ya está en tus favoritos', errors: [] })

    const list = await client.get('/api/v1/favorites').bearerToken(token)
    list.assertStatus(200)
    assert.deepEqual(
      list.body().data.map((m: { id: number }) => m.id),
      [movie.id]
    )
    assert.isString(list.body().data[0].favoritedAt)

    const removed = await client.delete(`/api/v1/favorites/${movie.id}`).bearerToken(token)
    removed.assertStatus(204)

    const again = await client.delete(`/api/v1/favorites/${movie.id}`).bearerToken(token)
    again.assertStatus(404)
    again.assertBodyContains({ message: 'Esta película no está en tus favoritos' })
  })

  test('newest favorite comes first', async ({ client, assert }) => {
    const token = await newSession(client)
    const [first, second] = await Movie.query().orderBy('id').limit(2)
    await client.post('/api/v1/favorites').bearerToken(token).json({ movieId: first.id })
    await new Promise((resolve) => setTimeout(resolve, 1100)) // created_at has 1 s precision
    await client.post('/api/v1/favorites').bearerToken(token).json({ movieId: second.id })

    const list = await client.get('/api/v1/favorites').bearerToken(token)
    assert.deepEqual(
      list.body().data.map((m: { id: number }) => m.id),
      [second.id, first.id]
    )
  })

  test('unknown or invalid movieId returns 422', async ({ client, assert }) => {
    const token = await newSession(client)

    const unknown = await client
      .post('/api/v1/favorites')
      .bearerToken(token)
      .json({ movieId: 999999 })
    unknown.assertStatus(422)
    assert.equal(unknown.body().errors[0].field, 'movieId')

    const missing = await client.post('/api/v1/favorites').bearerToken(token).json({})
    missing.assertStatus(422)
  })

  test("a user never sees another user's favorites", async ({ client, assert }) => {
    const alice = await newSession(client)
    const bob = await newSession(client)
    const movie = await Movie.findByOrFail('slug', 'soul')
    await client.post('/api/v1/favorites').bearerToken(alice).json({ movieId: movie.id })

    const bobList = await client.get('/api/v1/favorites').bearerToken(bob)
    bobList.assertStatus(200)
    assert.lengthOf(bobList.body().data, 0)

    // Bob cannot remove Alice's favorite either: for him it does not exist.
    const removed = await client.delete(`/api/v1/favorites/${movie.id}`).bearerToken(bob)
    removed.assertStatus(404)
  })

  test('sort=popular orders by number of favorites', async ({ client, assert }) => {
    const response = await client.get('/api/v1/movies').qs({ sort: 'popular', perPage: 50 })

    response.assertStatus(200)
    const counts = response.body().data.map((m: { favoritesCount: number }) => m.favoritesCount)
    assert.isTrue(counts.every((c: unknown) => typeof c === 'number'))
    assert.deepEqual(
      counts,
      [...counts].sort((a: number, b: number) => b - a)
    )
  })
})
