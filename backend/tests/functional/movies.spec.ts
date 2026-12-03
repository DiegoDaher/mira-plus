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

  test('lists genres', async ({ client, assert }) => {
    const response = await client.get('/api/v1/genres')

    response.assertStatus(200)
    assert.isAtLeast(response.body().data.length, 6)
  })
})
