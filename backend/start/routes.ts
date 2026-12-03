/*
|--------------------------------------------------------------------------
| Routes — Mira+ API v1
|--------------------------------------------------------------------------
|
| Public:   health, movies, genres
| Private:  .use(middleware.auth())
| Admin:    .use([middleware.auth(), middleware.role({ roles: ['admin'] })])
|
*/

import router from '@adonisjs/core/services/router'

const HealthController = () => import('#controllers/health_controller')
const MoviesController = () => import('#controllers/movies_controller')
const GenresController = () => import('#controllers/genres_controller')

router.get('/', async () => ({ app: 'mira-plus-api', docs: '/api/v1/health' }))

router
  .group(() => {
    router.get('health', [HealthController, 'show'])

    router.get('movies', [MoviesController, 'index'])
    router.get('movies/:id', [MoviesController, 'show']).where('id', router.matchers.number())

    router.get('genres', [GenresController, 'index'])
  })
  .prefix('/api/v1')
