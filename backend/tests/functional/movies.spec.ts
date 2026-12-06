import { test } from '@japa/runner'

/**
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 */
test.group('Movies', () => {
  test('lists movies with pagination meta', async ({ client, assert }) => {
    const response = await client.get('/api/v1/movies')

    response.assertStatus(200)
    const body = response.body()
    assert.isArray(body.data)
    assert.isAbove(body.meta.total, 0)
    assert.properties(body.data[0], ['id', 'title', 'posterUrl', 'genres'])
  })

  test('filters by title with ?q=', async ({ client, assert }) => {
    const response = await client.get('/api/v1/movies').qs({ q: 'coco' })

    response.assertStatus(200)
    assert.lengthOf(response.body().data, 1)
    assert.equal(response.body().data[0].title, 'Coco')
  })

  test('filters by genre slug', async ({ client, assert }) => {
    const response = await client.get('/api/v1/movies').qs({ genre: 'drama' })

    response.assertStatus(200)
    for (const movie of response.body().data) {
      assert.include(
        movie.genres.map((g: { slug: string }) => g.slug),
        'drama'
      )
    }
  })

  test('invalid year returns 422 with the standard error shape', async ({ client, assert }) => {
    const response = await client.get('/api/v1/movies').qs({ year: 'abc' })

    response.assertStatus(422)
    assert.isString(response.body().message)
    assert.equal(response.body().errors[0].field, 'year')
  })

  test('unknown movie returns 404', async ({ client }) => {
    const response = await client.get('/api/v1/movies/999999')

    response.assertStatus(404)
    response.assertBodyContains({ message: 'Recurso no encontrado' })
  })

  test('upcoming=true lists only future releases, soonest first', async ({ client, assert }) => {
    const response = await client.get('/api/v1/movies').qs({ upcoming: true })

    response.assertStatus(200)
    const movies = response.body().data as { isUpcoming: boolean; releaseDate: string }[]
    assert.isAtLeast(movies.length, 2)
    const today = new Date().toISOString().slice(0, 10)
    for (const movie of movies) {
      assert.isTrue(movie.isUpcoming)
      assert.isAtLeast(movie.releaseDate.localeCompare(today), 0)
    }
    const dates = movies.map((m) => m.releaseDate)
    assert.deepEqual(dates, [...dates].sort())
  })

  test('GET /movies/upcoming is the same list and includes trailers', async ({
    client,
    assert,
  }) => {
    const shortcut = await client.get('/api/v1/movies/upcoming')
    const filtered = await client.get('/api/v1/movies').qs({ upcoming: true })

    shortcut.assertStatus(200)
    assert.deepEqual(
      shortcut.body().data.map((m: { id: number }) => m.id),
      filtered.body().data.map((m: { id: number }) => m.id)
    )
    assert.property(shortcut.body().data[0], 'trailerUrl')
    assert.match(shortcut.body().data[0].trailerUrl, /^https:\/\/www\.youtube\.com\//)
  })

  test('upcoming=false leaves upcoming releases out of the catalogue', async ({
    client,
    assert,
  }) => {
    const response = await client.get('/api/v1/movies').qs({ upcoming: false, perPage: 50 })

    response.assertStatus(200)
    for (const movie of response.body().data) {
      assert.isFalse(movie.isUpcoming)
    }
  })

  test('lists genres', async ({ client, assert }) => {
    const response = await client.get('/api/v1/genres')

    response.assertStatus(200)
    assert.isAtLeast(response.body().data.length, 6)
  })
})
