/*
|--------------------------------------------------------------------------
| Routes — Mira+ API v1
|--------------------------------------------------------------------------
|
| Public:   health, movies, genres, cinemas, showtimes, events, reviews (GET), auth/register, auth/login
| Private:  .use(middleware.auth())  → auth/logout, auth/me, users/me/*, favorites, POST/PATCH/DELETE reviews, reservations
| Admin:    .use([middleware.auth(), middleware.role({ roles: ['admin'] })])  → POST/PATCH/DELETE events
|
*/

import router from '@adonisjs/core/services/router'
import { middleware } from '#start/kernel'

const HealthController = () => import('#controllers/health_controller')
const MoviesController = () => import('#controllers/movies_controller')
const GenresController = () => import('#controllers/genres_controller')
const AuthController = () => import('#controllers/auth_controller')
const ProfileController = () => import('#controllers/profile_controller')
const EventsController = () => import('#controllers/events_controller')
const CinemasController = () => import('#controllers/cinemas_controller')
const FavoritesController = () => import('#controllers/favorites_controller')
const ReviewsController = () => import('#controllers/reviews_controller')
const ShowtimesController = () => import('#controllers/showtimes_controller')
const ReservationsController = () => import('#controllers/reservations_controller')

router.get('/', async () => ({ app: 'mira-plus-api', docs: '/api/v1/health' }))

router
  .group(() => {
    router.get('health', [HealthController, 'show'])

    router.get('movies', [MoviesController, 'index'])
    router.get('movies/upcoming', [MoviesController, 'upcoming'])
    router.get('movies/search', [MoviesController, 'search'])
    router.get('movies/:id', [MoviesController, 'show']).where('id', router.matchers.number())

    router.get('genres', [GenresController, 'index'])
    router.get('cinemas', [CinemasController, 'index'])
    router.get('cinemas/:id', [CinemasController, 'show']).where('id', router.matchers.number())

    router.get('showtimes', [ShowtimesController, 'index'])
    router.get('showtimes/:id', [ShowtimesController, 'show']).where('id', router.matchers.number())
    router
      .get('showtimes/:id/seats', [ShowtimesController, 'seats'])
      .where('id', router.matchers.number())

    router
      .group(() => {
        router.post('', [ReservationsController, 'store'])
        router.get('me', [ReservationsController, 'mine'])
        router.get(':id', [ReservationsController, 'show']).where('id', router.matchers.number())
        router
          .patch(':id/cancel', [ReservationsController, 'cancel'])
          .where('id', router.matchers.number())
      })
      .prefix('reservations')
      .use(middleware.auth())

    router.get('events', [EventsController, 'index'])
    router.get('events/:id', [EventsController, 'show']).where('id', router.matchers.number())
    router
      .group(() => {
        router.post('events', [EventsController, 'store'])
        router
          .patch('events/:id', [EventsController, 'update'])
          .where('id', router.matchers.number())
        router
          .delete('events/:id', [EventsController, 'destroy'])
          .where('id', router.matchers.number())
      })
      .use([middleware.auth(), middleware.role({ roles: ['admin'] })])

    router.get('reviews', [ReviewsController, 'index'])
    router
      .group(() => {
        router.post('reviews', [ReviewsController, 'store'])
        router
          .patch('reviews/:id', [ReviewsController, 'update'])
          .where('id', router.matchers.number())
        router
          .delete('reviews/:id', [ReviewsController, 'destroy'])
          .where('id', router.matchers.number())
      })
      .use(middleware.auth())

    router
      .group(() => {
        router.get('favorites', [FavoritesController, 'index'])
        router.post('favorites', [FavoritesController, 'store'])
        router
          .delete('favorites/:movieId', [FavoritesController, 'destroy'])
          .where('movieId', router.matchers.number())
      })
      .use(middleware.auth())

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
