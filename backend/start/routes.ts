/*
|--------------------------------------------------------------------------
| Routes — Mira+ API v1
|--------------------------------------------------------------------------
|
| Public:   health, movies, genres, auth/register, auth/login
| Private:  .use(middleware.auth())  → auth/logout, auth/me, users/me/*
| Admin:    .use([middleware.auth(), middleware.role({ roles: ['admin'] })])
|
*/

import router from '@adonisjs/core/services/router'
import { middleware } from '#start/kernel'

const HealthController = () => import('#controllers/health_controller')
const MoviesController = () => import('#controllers/movies_controller')
const GenresController = () => import('#controllers/genres_controller')
const AuthController = () => import('#controllers/auth_controller')
const ProfileController = () => import('#controllers/profile_controller')

router.get('/', async () => ({ app: 'mira-plus-api', docs: '/api/v1/health' }))

router
  .group(() => {
    router.get('health', [HealthController, 'show'])

    router.get('movies', [MoviesController, 'index'])
    router.get('movies/upcoming', [MoviesController, 'upcoming'])
    router.get('movies/:id', [MoviesController, 'show']).where('id', router.matchers.number())

    router.get('genres', [GenresController, 'index'])

    router
      .group(() => {
        router.post('register', [AuthController, 'register'])
        router.post('login', [AuthController, 'login'])
        router
          .group(() => {
            router.post('logout', [AuthController, 'logout'])
            router.get('me', [AuthController, 'me'])
          })
          .use(middleware.auth())
      })
      .prefix('auth')

    router
      .group(() => {
        router.get('', [ProfileController, 'show'])
        router.patch('', [ProfileController, 'update'])
        router.put('preferences', [ProfileController, 'updatePreferences'])
        router.patch('password', [ProfileController, 'changePassword'])
      })
      .prefix('users/me')
      .use(middleware.auth())
  })
  .prefix('/api/v1')
