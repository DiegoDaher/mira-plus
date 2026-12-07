import { test } from '@japa/runner'
import User from '#models/user'

/**
 * Requires `node ace migration:run && node ace db:seed` beforehand.
 * Accounts created here use the @auth.test domain and are removed afterwards.
 */
const newAccount = () => ({
  fullName: 'Prueba Auth',
  email: `auth-${Date.now()}-${Math.round(Math.random() * 1e6)}@auth.test`,
  password: 'Secreta123!',
  passwordConfirmation: 'Secreta123!',
})

test.group('Auth', (group) => {
  group.teardown(async () => {
    await User.query().where('email', 'like', '%@auth.test').delete()
  })

  test('register creates a user and returns a bearer token', async ({ client, assert }) => {
    const account = newAccount()
    const response = await client.post('/api/v1/auth/register').json(account)

    response.assertStatus(201)
    const { data } = response.body()
    assert.equal(data.user.email, account.email)
    assert.equal(data.user.role, 'user')
    assert.notProperty(data.user, 'password')
    assert.equal(data.token.type, 'bearer')
    assert.isString(data.token.value)
  })

  test('register rejects a duplicated email with 422', async ({ client, assert }) => {
    const response = await client
      .post('/api/v1/auth/register')
      .json({ ...newAccount(), email: 'user@miraplus.test' })

    response.assertStatus(422)
    assert.equal(response.body().errors[0].field, 'email')
  })

  test('register validates password confirmation', async ({ client, assert }) => {
    const response = await client
      .post('/api/v1/auth/register')
      .json({ ...newAccount(), passwordConfirmation: 'otra-cosa' })

    response.assertStatus(422)
    assert.equal(response.body().errors[0].field, 'password')
  })

  test('login with valid credentials returns a token', async ({ client, assert }) => {
    const response = await client
      .post('/api/v1/auth/login')
      .json({ email: 'user@miraplus.test', password: 'User123!' })

    response.assertStatus(200)
    assert.isString(response.body().data.token.value)
  })

  test('login with a wrong password returns 401', async ({ client }) => {
    const response = await client
      .post('/api/v1/auth/login')
      .json({ email: 'user@miraplus.test', password: 'incorrecta' })

    response.assertStatus(401)
    response.assertBodyContains({ message: 'Credenciales inválidas' })
  })

  test('me requires a token', async ({ client }) => {
    const response = await client.get('/api/v1/auth/me')

    response.assertStatus(401)
    response.assertBodyContains({ message: 'No autenticado' })
  })

  test('me returns the user and logout revokes the token', async ({ client, assert }) => {
    const register = await client.post('/api/v1/auth/register').json(newAccount())
    const token = register.body().data.token.value as string

    const me = await client.get('/api/v1/auth/me').bearerToken(token)
    me.assertStatus(200)
    assert.equal(me.body().data.email, register.body().data.user.email)

    const logout = await client.post('/api/v1/auth/logout').bearerToken(token)
    logout.assertStatus(204)

    const after = await client.get('/api/v1/auth/me').bearerToken(token)
    after.assertStatus(401)
  })
})
