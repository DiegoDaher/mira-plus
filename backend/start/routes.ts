/*
|--------------------------------------------------------------------------
| Routes — Mira+ API v1
|--------------------------------------------------------------------------
|
| Public:   health, movies, genres, cinemas, showtimes, events, reviews (GET), auth/register, auth/login
| Private:  .use(middleware.auth())  → auth/logout, auth/me, users/me/*, favorites, POST/PATCH/DELETE reviews, reservations,
|           notifications (req. 16)
| Admin:    .use([middleware.auth(), middleware.role({ roles: ['admin'] })])  → writes of movies, genres,
|           cinemas, rooms (+ seats), showtimes and events; reads under /admin (panel, req. 17);
|           PLUS: tickets/verify, tickets/check-in, tickets/attendance and ticket-scans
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
const RoomsController = () => import('#controllers/rooms_controller')
const AdminUsersController = () => import('#controllers/admin_users_controller')
const AdminStatsController = () => import('#controllers/admin_stats_controller')
const TicketsController = () => import('#controllers/tickets_controller')
const NotificationsController = () => import('#controllers/notifications_controller')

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
        // PLUS · boleto digital con QR (only the owner).
        router.get('me/tickets', [TicketsController, 'wallet'])
        router.get(':id', [ReservationsController, 'show']).where('id', router.matchers.number())
        router.get(':id/ticket', [TicketsController, 'show']).where('id', router.matchers.number())
        router
          .patch(':id/cancel', [ReservationsController, 'cancel'])
          .where('id', router.matchers.number())
      })
      .prefix('reservations')
      .use(middleware.auth())

    router.get('events', [EventsController, 'index'])
    router.get('events/:id', [EventsController, 'show']).where('id', router.matchers.number())
    /*
     * Requirement 17: admin panel. Writes live on each resource; admin-only reads under /admin.
     * Deleting something with confirmed reservations for upcoming showtimes → 409.
     */
    router
      .group(() => {
        const num = router.matchers.number()

        router.post('movies', [MoviesController, 'store'])
        router.patch('movies/:id', [MoviesController, 'update']).where('id', num)
        router.delete('movies/:id', [MoviesController, 'destroy']).where('id', num)

        router.post('genres', [GenresController, 'store'])
        router.patch('genres/:id', [GenresController, 'update']).where('id', num)
        router.delete('genres/:id', [GenresController, 'destroy']).where('id', num)

        router.post('cinemas', [CinemasController, 'store'])
        router.patch('cinemas/:id', [CinemasController, 'update']).where('id', num)
        router.delete('cinemas/:id', [CinemasController, 'destroy']).where('id', num)

        router.post('cinemas/:id/rooms', [RoomsController, 'store']).where('id', num)
        router.patch('rooms/:id', [RoomsController, 'update']).where('id', num)
        router.put('rooms/:id/seats', [RoomsController, 'replaceSeats']).where('id', num)
        router.delete('rooms/:id', [RoomsController, 'destroy']).where('id', num)

        router.post('showtimes', [ShowtimesController, 'store'])
        router.patch('showtimes/:id', [ShowtimesController, 'update']).where('id', num)
        router.delete('showtimes/:id', [ShowtimesController, 'destroy']).where('id', num)

        router
          .group(() => {
            router.get('rooms/:id', [RoomsController, 'show']).where('id', num)
            router.get('showtimes', [ShowtimesController, 'adminIndex'])
            router.get('stats', [AdminStatsController, 'show'])
            router.get('users', [AdminUsersController, 'index'])
            router.patch('users/:id/role', [AdminUsersController, 'updateRole']).where('id', num)
            router.get('reservations', [ReservationsController, 'adminIndex'])
            router
              .patch('reservations/:id/cancel', [ReservationsController, 'adminCancel'])
              .where('id', num)
            router.get('reviews', [ReviewsController, 'adminIndex'])

            // PLUS · control de acceso con QR: validate at the door and the access log.
            router.post('tickets/verify', [TicketsController, 'verify'])
            router.post('tickets/check-in', [TicketsController, 'checkIn'])
            router.get('tickets/attendance', [TicketsController, 'attendance'])
            router.get('ticket-scans', [TicketsController, 'scans'])
          })
          .prefix('admin')
      })
      .use([middleware.auth(), middleware.role({ roles: ['admin'] })])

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

    // Requirement 16: avisos (releases and events by profile preferences, reservation reminders).
    router
      .group(() => {
        router.get('', [NotificationsController, 'index'])
        router.get('unread-count', [NotificationsController, 'unreadCount'])
        router.patch('read-all', [NotificationsController, 'markAllRead'])
        router
          .patch(':id/read', [NotificationsController, 'markRead'])
          .where('id', router.matchers.number())
        router
          .delete(':id', [NotificationsController, 'destroy'])
          .where('id', router.matchers.number())
      })
      .prefix('notifications')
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
