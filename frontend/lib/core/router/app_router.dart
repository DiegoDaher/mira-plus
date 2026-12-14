import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/admin/admin_routes.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/view_models/session_view_model.dart';
import '../../features/cinemas/screens/cinema_detail_screen.dart';
import '../../features/cinemas/screens/cinemas_screen.dart';
import '../../features/cinemas/services/cinema_service.dart';
import '../../features/cinemas/view_models/cinemas_view_model.dart';
import '../../features/events/screens/event_detail_screen.dart';
import '../../features/events/screens/events_screen.dart';
import '../../features/events/services/event_service.dart';
import '../../features/events/view_models/events_view_model.dart';
import '../../features/favorites/screens/favorites_screen.dart';
import '../../features/movies/screens/catalog_screen.dart';
import '../../features/movies/screens/movie_detail_screen.dart';
import '../../features/movies/screens/upcoming_screen.dart';
import '../../features/movies/services/movie_service.dart';
import '../../features/movies/view_models/catalog_view_model.dart';
import '../../features/movies/view_models/movie_detail_view_model.dart';
import '../../features/movies/view_models/upcoming_view_model.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/plus/screens/plus_screen.dart';
import '../../features/plus/screens/ticket_qr_screen.dart';
import '../../features/plus/services/door_service.dart';
import '../../features/plus/services/ticket_service.dart';
import '../../features/plus/view_models/door_check_view_model.dart';
import '../../features/plus/view_models/ticket_qr_view_model.dart';
import '../../features/plus/view_models/ticket_wallet_view_model.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/services/profile_service.dart';
import '../../features/profile/view_models/profile_view_model.dart';
import '../../features/reservations/screens/my_reservations_screen.dart';
import '../../features/reservations/screens/reservation_detail_screen.dart';
import '../../features/reservations/screens/seat_selection_screen.dart';
import '../../features/reservations/services/reservation_service.dart';
import '../../features/reservations/view_models/reservations_view_model.dart';
import '../../features/reservations/view_models/seat_selection_view_model.dart';
import '../../features/reviews/screens/reviews_feed_screen.dart';
import '../../features/reviews/services/review_service.dart';
import '../../features/reviews/view_models/movie_reviews_view_model.dart';
import '../../features/reviews/view_models/reviews_feed_view_model.dart';
import '../../features/showtimes/screens/movie_showtimes_screen.dart';
import '../../features/showtimes/services/showtime_service.dart';
import '../../features/showtimes/view_models/showtimes_view_model.dart';
import '../../features/showtimes/widgets/showtimes_panel.dart';
import '../layouts/app_shell.dart';
import '../widgets/coming_soon_screen.dart';
import 'app_modules.dart';

/// Routes that need a logged-in user.
const protectedPaths = ['/perfil', '/favoritos', '/reservas', '/avisos', '/admin', '/plus'];

/// Routes only for guests (a logged-in user is sent to the profile).
const guestOnlyPaths = ['/login', '/registro'];

bool _matches(String location, List<String> paths) =>
    paths.any((p) => location == p || location.startsWith('$p/'));

/// Routes only for admins (requirement 17): anyone else is sent to the billboard.
const adminPaths = ['/admin'];

/// Pure redirect rule, kept apart from GoRouter so it can be unit tested.
String? sessionRedirect(SessionState state, Uri uri, {bool isAdmin = false}) {
  final path = uri.path;
  if (state == SessionState.unknown) return null; // wait for restore()
  if (state == SessionState.guest && _matches(path, protectedPaths)) {
    return Uri(path: '/login', queryParameters: {'from': uri.toString()}).toString();
  }
  if (state == SessionState.authenticated && !isAdmin && _matches(path, adminPaths)) {
    return '/cartelera';
  }
  if (state == SessionState.authenticated && _matches(path, guestOnlyPaths)) {
    return uri.queryParameters['from'] ?? '/perfil';
  }
  return null;
}

GoRouter createRouter(SessionViewModel session) {
  final custom = {
    '/cartelera', '/estrenos', '/eventos', '/cines', '/reservas', '/favoritos', '/resenas', '/perfil',
    '/admin', '/plus', '/avisos',
  };
  return GoRouter(
    initialLocation: '/cartelera',
    refreshListenable: session,
    redirect: (context, state) =>
        sessionRedirect(session.state, state.uri, isAdmin: session.user?.isAdmin ?? false),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/cartelera'),
      adminShellRoute(),
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/cartelera',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => CatalogViewModel(ctx.read<MovieService>())..init(),
                child: const CatalogScreen(),
              ),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => _movieDetail(session, state, const MovieDetailScreen()),
                routes: [_movieShowtimes('/cartelera')],
              ),
            ],
          ),
          GoRoute(
            path: '/estrenos',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => UpcomingViewModel(ctx.read<MovieService>())..load(),
                child: const UpcomingScreen(),
              ),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => _movieDetail(
                  session,
                  state,
                  const MovieDetailScreen(backPath: '/estrenos', backLabel: 'Volver a estrenos'),
                ),
                routes: [_movieShowtimes('/estrenos')],
              ),
            ],
          ),
          GoRoute(
            path: '/eventos',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => EventsViewModel(ctx.read<EventService>())..load(),
                child: const EventsScreen(),
              ),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return ChangeNotifierProvider(
                    create: (ctx) => EventDetailViewModel(ctx.read<EventService>(), id)..load(),
                    child: const EventDetailScreen(),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: '/cines',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => CinemasViewModel(ctx.read<CinemaService>())..load(),
                child: const CinemasScreen(),
              ),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return MultiProvider(
                    providers: [
                      ChangeNotifierProvider(
                        create: (ctx) => CinemaDetailViewModel(ctx.read<CinemaService>(), id)..load(),
                      ),
                      ChangeNotifierProvider(
                        create: (ctx) =>
                            ShowtimesViewModel(ctx.read<ShowtimeService>(), cinemaId: id)..load(),
                      ),
                    ],
                    child: const CinemaDetailScreen(showtimes: ShowtimesPanel(title: 'Funciones')),
                  );
                },
              ),
            ],
          ),
          // Requirement 15. Protected (protectedPaths): a guest goes to /login?from=… and comes back.
          // Sibling routes on purpose (not children of /reservas): a child would keep the list
          // page alive underneath, and "Mis reservas" would show it stale after booking.
          GoRoute(
            path: '/reservas',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => MyReservationsViewModel(ctx.read<ReservationService>())..load(),
                child: const MyReservationsScreen(),
              ),
            ),
          ),
          GoRoute(
            path: '/reservas/funcion/:showtimeId',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['showtimeId'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ChangeNotifierProvider(
                  create: (ctx) => SeatSelectionViewModel(ctx.read<ReservationService>(), id)..load(),
                  child: const SeatSelectionScreen(),
                ),
              );
            },
          ),
          GoRoute(
            path: '/reservas/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ChangeNotifierProvider(
                  create: (ctx) =>
                      ReservationDetailViewModel(ctx.read<ReservationService>(), id)..load(),
                  child: ReservationDetailScreen(isNew: state.uri.queryParameters['nueva'] == '1'),
                ),
              );
            },
          ),
          // PLUS · boleto digital con QR. TicketWalletViewModel is app-wide (app.dart).
          // Admins also get «Validar entrada» (the API answers 403 to anyone else).
          GoRoute(
            path: '/plus',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => DoorCheckViewModel(ctx.read<DoorService>()),
                child: const PlusScreen(),
              ),
            ),
          ),
          GoRoute(
            path: '/plus/boleto/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              final from = state.uri.queryParameters['from'];
              return NoTransitionPage(
                child: ChangeNotifierProvider(
                  create: (ctx) => TicketQrViewModel(
                    ctx.read<TicketService>(),
                    ctx.read<TicketWalletViewModel>(),
                    id,
                  )..load(),
                  child: from == null
                      ? const TicketQrScreen()
                      : TicketQrScreen(backPath: from, backLabel: 'Volver al boleto'),
                ),
              );
            },
          ),
          // Requirement 16. NotificationsViewModel is app-wide (app.dart): the bell badge shares it.
          GoRoute(
            path: '/avisos',
            pageBuilder: (context, state) => const NoTransitionPage(child: NotificationsScreen()),
          ),
          // FavoritesViewModel is app-wide (app.dart): the hearts in other screens share it.
          GoRoute(
            path: '/favoritos',
            pageBuilder: (context, state) => const NoTransitionPage(child: FavoritesScreen()),
          ),
          GoRoute(
            path: '/resenas',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => ReviewsFeedViewModel(
                  ctx.read<ReviewService>(),
                  ctx.read<MovieService>(),
                )..init(),
                child: const ReviewsFeedScreen(),
              ),
            ),
          ),
          GoRoute(
            path: '/login',
            pageBuilder: (context, state) =>
                NoTransitionPage(child: LoginScreen(from: state.uri.queryParameters['from'])),
          ),
          GoRoute(
            path: '/registro',
            pageBuilder: (context, state) =>
                NoTransitionPage(child: RegisterScreen(from: state.uri.queryParameters['from'])),
          ),
          GoRoute(
            path: '/perfil',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => ProfileViewModel(
                  ctx.read<ProfileService>(),
                  ctx.read<MovieService>(),
                  onAccountChanged: session.updateUser,
                )..load(),
                child: const ProfileScreen(),
              ),
            ),
          ),
          for (final module in appModules.where((m) => !custom.contains(m.path)))
            GoRoute(
              path: module.path,
              pageBuilder: (context, state) =>
                  NoTransitionPage(child: ComingSoonScreen(module: module)),
            ),
        ],
      ),
    ],
  );
}

/// "Funciones" of a movie, under its detail: /cartelera/:id/funciones (or /estrenos/…).
GoRoute _movieShowtimes(String base) => GoRoute(
      path: 'funciones',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
        return MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (ctx) => MovieDetailViewModel(ctx.read<MovieService>(), id)..load(),
            ),
            ChangeNotifierProvider(
              create: (ctx) => ShowtimesViewModel(ctx.read<ShowtimeService>(), movieId: id)..load(),
            ),
          ],
          child: MovieShowtimesScreen(backPath: '$base/$id'),
        );
      },
    );

/// Movie detail (from Cartelera or Estrenos): the movie plus its reviews block.
/// After a review changes, the detail re-reads the movie to update the community score.
Widget _movieDetail(SessionViewModel session, GoRouterState state, Widget screen) {
  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (ctx) => MovieDetailViewModel(ctx.read<MovieService>(), id)..load(),
      ),
      ChangeNotifierProvider(
        create: (ctx) => MovieReviewsViewModel(
          ctx.read<ReviewService>(),
          session,
          id,
          onChanged: ctx.read<MovieDetailViewModel>().refresh,
        )..load(),
      ),
    ],
    child: screen,
  );
}
