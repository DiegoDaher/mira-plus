import { test } from '@japa/runner'
import type { ApiClient } from '@japa/api-client'
import Movie from '#models/movie'
import User from '#models/user'

/**
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Accounts use the @reviews.test domain and are removed afterwards (their reviews cascade).
 */
async function newSession(client: ApiClient) {
  const password = 'Secreta123!'
  const email = `rev-${Date.now()}-${Math.round(Math.random() * 1e6)}@reviews.test`
  const response = await client
    .post('/api/v1/auth/register')
    .json({ fullName: 'Reseñas Demo', email, password, passwordConfirmation: password })
  return response.body().data.token.value as string
}

async function adminToken(client: ApiClient) {
  const response = await client
    .post('/api/v1/auth/login')
    .json({ email: 'admin@miraplus.test', password: 'Admin123!' })
  return response.body().data.token.value as string
}

test.group('Reviews', (group) => {
  group.teardown(async () => {
    await User.query().where('email', 'like', '%@reviews.test').delete()
  })

  test('the feed is public and joins author and movie (never the email)', async ({
    client,
    assert,
  }) => {
    const response = await client.get('/api/v1/reviews').qs({ perPage: 5 })

    response.assertStatus(200)
    const { meta, data } = response.body()
    assert.isAtLeast(meta.total, 1)
    const review = data[0]
    assert.properties(review, ['id', 'rating', 'comment', 'createdAt', 'user', 'movie'])
    assert.properties(review.user, ['id', 'fullName'])
    assert.notProperty(review.user, 'email')
    assert.properties(review.movie, ['id', 'title', 'posterUrl'])
    const dates = data.map((r: { createdAt: string }) => r.createdAt)
    assert.deepEqual(dates, [...dates].sort().reverse())
  })

  test('filters by movie', async ({ client, assert }) => {
    const coco = await Movie.findByOrFail('slug', 'coco')
    const response = await client.get('/api/v1/reviews').qs({ movieId: coco.id })

    response.assertStatus(200)
    assert.isAtLeast(response.body().data.length, 1)
    for (const review of response.body().data) assert.equal(review.movie.id, coco.id)
  })

  test('writing requires a token', async ({ client }) => {
    const created = await client
      .post('/api/v1/reviews')
      .json({ movieId: 1, rating: 5, comment: 'Genial' })
    created.assertStatus(401)
  })

  test('rating must be an integer from 1 to 5', async ({ client, assert }) => {
    const token = await newSession(client)
    const movie = await Movie.findByOrFail('slug', 'soul')

    for (const rating of [0, 6, 3.5]) {
      const response = await client
        .post('/api/v1/reviews')
        .bearerToken(token)
        .json({ movieId: movie.id, rating, comment: 'Una opinión' })
      response.assertStatus(422)
      assert.equal(response.body().errors[0].field, 'rating')
    }

    const short = await client
      .post('/api/v1/reviews')
      .bearerToken(token)
      .json({ movieId: movie.id, rating: 4, comment: 'ok' })
    short.assertStatus(422)
    assert.equal(short.body().errors[0].field, 'comment')

    const unknown = await client
      .post('/api/v1/reviews')
      .bearerToken(token)
      .json({ movieId: 999999, rating: 4, comment: 'No existe' })
    unknown.assertStatus(422)
    assert.equal(unknown.body().errors[0].field, 'movieId')
  })

  test('publish → second one 409 → edit → score in the detail → delete', async ({
    client,
    assert,
  }) => {
    const token = await newSession(client)
    const movie = await Movie.findByOrFail('slug', 'el-viaje-de-chihiro')
    const beforeResponse = await client.get(`/api/v1/movies/${movie.id}`)
    const before = beforeResponse.body().data

    const created = await client
      .post('/api/v1/reviews')
      .bearerToken(token)
      .json({ movieId: movie.id, rating: 2, comment: '  Bonita, pero larga.  ' })
    created.assertStatus(201)
    const review = created.body().data
    assert.equal(review.comment, 'Bonita, pero larga.')
    assert.equal(review.user.fullName, 'Reseñas Demo')
    assert.equal(review.movie.id, movie.id)

    const second = await client
      .post('/api/v1/reviews')
      .bearerToken(token)
      .json({ movieId: movie.id, rating: 5, comment: 'Otra opinión' })
    second.assertStatus(409)

    const edited = await client
      .patch(`/api/v1/reviews/${review.id}`)
      .bearerToken(token)
      .json({ rating: 5 })
    edited.assertStatus(200)
    assert.equal(edited.body().data.rating, 5)
    assert.equal(edited.body().data.comment, 'Bonita, pero larga.')

    const detailResponse = await client.get(`/api/v1/movies/${movie.id}`)
    const detail = detailResponse.body().data
    assert.equal(detail.reviewsCount, before.reviewsCount + 1)
    assert.isNumber(detail.reviewsAvg)
    assert.isAtLeast(detail.reviewsAvg, 1)
    assert.isAtMost(detail.reviewsAvg, 5)

    const removed = await client.delete(`/api/v1/reviews/${review.id}`).bearerToken(token)
    removed.assertStatus(204)
    const gone = await client.delete(`/api/v1/reviews/${review.id}`).bearerToken(token)
    gone.assertStatus(404)
  })

  test("nobody edits someone else's review; an admin can delete it", async ({ client, assert }) => {
    const author = await newSession(client)
    const other = await newSession(client)
    const movie = await Movie.findByOrFail('slug', 'toy-story')
    const created = await client
      .post('/api/v1/reviews')
      .bearerToken(author)
      .json({ movieId: movie.id, rating: 3, comment: 'Para moderar' })
    const id = created.body().data.id

    const edit = await client
      .patch(`/api/v1/reviews/${id}`)
      .bearerToken(other)
      .json({ comment: 'Te la cambio' })
    edit.assertStatus(403)
    assert.equal(edit.body().message, 'Solo puedes editar tus propias reseñas')

    const remove = await client.delete(`/api/v1/reviews/${id}`).bearerToken(other)
    remove.assertStatus(403)

    const moderated = await client
      .delete(`/api/v1/reviews/${id}`)
      .bearerToken(await adminToken(client))
    moderated.assertStatus(204)
  })

  test('a movie without reviews has reviewsAvg null', async ({ client, assert }) => {
    const movie = await Movie.findByOrFail('slug', 'wish')
    const response = await client.get(`/api/v1/movies/${movie.id}`)

    response.assertStatus(200)
    assert.equal(response.body().data.reviewsCount, 0)
    assert.isNull(response.body().data.reviewsAvg)
  })
})
