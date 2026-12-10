import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import Genre from '#models/genre'
import Movie from '#models/movie'
import User from '#models/user'

/**
 * Requirement 17: catalog administration (movies and genres).
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Rows created here start with "Test admin" and accounts use @admin-catalog.test.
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
  const email = `cat-${Date.now()}-${Math.round(Math.random() * 1e6)}@admin-catalog.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Catálogo Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

const moviePayload = (genreIds: number[]) => ({
  title: 'Test admin película',
  synopsis: 'Película creada por las pruebas del panel administrativo.',
  year: 2026,
  durationMin: 118,
  classification: 'B',
  rating: 8.4,
  posterUrl: 'https://example.com/poster.jpg',
  releaseDate: '2026-12-25',
  isUpcoming: true,
  genreIds,
})

test.group('Admin · catalog', (group) => {
  group.teardown(async () => {
    await Movie.query().where('title', 'like', 'Test admin%').delete()
    await Genre.query().where('name', 'like', 'Test admin%').delete()
    await User.query().where('email', 'like', '%@admin-catalog.test').delete()
  })

  test('writing the catalog needs a token (401) and the admin role (403)', async ({
    client,
    assert,
  }) => {
    const genres = await Genre.query().limit(1)
    assert.equal(
      await statusOf(client.post('/api/v1/movies').json(moviePayload([genres[0].id]))),
      401
    )

    const token = await userToken(client)
    const response = await client
      .post('/api/v1/movies')
      .bearerToken(token)
      .json(moviePayload([genres[0].id]))
    response.assertStatus(403)
  })

  test('an admin creates, edits and deletes a movie with its genres', async ({
    client,
    assert,
  }) => {
    const token = await adminToken(client)
    const genres = await Genre.query().orderBy('id').limit(2)

    const created = await client
      .post('/api/v1/movies')
      .bearerToken(token)
      .json(moviePayload(genres.map((g) => g.id)))
    created.assertStatus(201)
    const movie = created.body().data
    assert.equal(movie.slug, 'test-admin-pelicula')
    assert.equal(movie.releaseDate, '2026-12-25')
    assert.sameMembers(
      movie.genres.map((g: { id: number }) => g.id),
      genres.map((g) => g.id)
    )

    const again = await client.post('/api/v1/movies').bearerToken(token).json(moviePayload([]))
    assert.equal(again.body().data.slug, 'test-admin-pelicula-2')

    const updated = await client
      .patch(`/api/v1/movies/${movie.id}`)
      .bearerToken(token)
      .json({ title: 'Test admin película editada', genreIds: [genres[0].id], isUpcoming: false })
    updated.assertStatus(200)
    assert.equal(updated.body().data.title, 'Test admin película editada')
    assert.equal(updated.body().data.slug, 'test-admin-pelicula')
    assert.lengthOf(updated.body().data.genres, 1)

    assert.equal(
      await statusOf(client.delete(`/api/v1/movies/${movie.id}`).bearerToken(token)),
      204
    )
    assert.equal(await statusOf(client.get(`/api/v1/movies/${movie.id}`)), 404)
  })

  test('validates the movie: 422 per field', async ({ client, assert }) => {
    const token = await adminToken(client)
    const response = await client
      .post('/api/v1/movies')
      .bearerToken(token)
      .json({
        title: '',
        synopsis: 'corta',
        year: 1800,
        durationMin: 5,
        classification: 'X',
        posterUrl: 'no-es-url',
        genreIds: [999999],
      })

    response.assertStatus(422)
    const fields = response.body().errors.map((e: { field: string }) => e.field)
    for (const field of [
      'title',
      'synopsis',
      'year',
      'durationMin',
      'classification',
      'posterUrl',
    ]) {
      assert.include(fields, field)
    }
  })

  test('genres: create, rename (slug follows), 409 on a repeated name or while in use', async ({
    client,
    assert,
  }) => {
    const token = await adminToken(client)

    const created = await client
      .post('/api/v1/genres')
      .bearerToken(token)
      .json({ name: 'Test admin género' })
    created.assertStatus(201)
    const genre = created.body().data
    assert.equal(genre.slug, 'test-admin-genero')
    assert.equal(genre.moviesCount, 0)

    const repeated = await client
      .post('/api/v1/genres')
      .bearerToken(token)
      .json({ name: 'Test admin género' })
    repeated.assertStatus(409)

    const renamed = await client
      .patch(`/api/v1/genres/${genre.id}`)
      .bearerToken(token)
      .json({ name: 'Test admin género nuevo' })
    renamed.assertStatus(200)
    assert.equal(renamed.body().data.slug, 'test-admin-genero-nuevo')

    const movie = await client
      .post('/api/v1/movies')
      .bearerToken(token)
      .json(moviePayload([genre.id]))
    movie.assertStatus(201)

    const inUse = await client.delete(`/api/v1/genres/${genre.id}`).bearerToken(token)
    inUse.assertStatus(409)
    assert.equal(inUse.body().errors[0].meta.movies, 1)

    await client.delete(`/api/v1/movies/${movie.body().data.id}`).bearerToken(token)
    assert.equal(
      await statusOf(client.delete(`/api/v1/genres/${genre.id}`).bearerToken(token)),
      204
    )
  })

  test('the public genre list includes how many movies use each one', async ({
    client,
    assert,
  }) => {
    const response = await client.get('/api/v1/genres')
    response.assertStatus(200)
    assert.properties(response.body().data[0], ['id', 'name', 'slug', 'moviesCount'])
  })
})
