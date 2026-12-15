import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/paged_result.dart';
import '../events/models/cinema_event.dart';
import '../plus/screens/admin_access_screen.dart';
import '../plus/services/door_service.dart';
import '../plus/view_models/door_check_view_model.dart';
import '../movies/models/movie.dart';
import '../reservations/models/reservation.dart';
import 'models/admin_models.dart';
import 'screens/admin_cinemas_screens.dart';
import 'screens/admin_movies_screens.dart';
import 'screens/admin_overview_screen.dart';
import 'screens/admin_people_screens.dart';
import 'screens/admin_schedule_screens.dart';
import 'services/admin_catalog_service.dart';
import 'services/admin_people_service.dart';
import 'services/admin_schedule_service.dart';
import 'services/admin_venue_service.dart';
import 'view_models/admin_view_models.dart';
import 'widgets/admin_shell.dart';

/// Requirement 17: every page of the admin panel, inside its own [AdminShell]
/// (not the app's AppShell). Only admins get here: see `sessionRedirect`.
/// Lists create their ViewModel with `..load()`; editors load themselves (AdminEditorState).
ShellRoute adminShellRoute() => ShellRoute(
  builder: (context, state, child) => AdminShell(location: state.uri.path, child: child),
  routes: [
    _page(
      '/admin',
      (s) => ChangeNotifierProvider(
        create: (ctx) => AdminOverviewViewModel(ctx.read<AdminPeopleService>())..load(),
        child: const AdminOverviewScreen(),
      ),
    ),

    // Contenido
    _page(
      '/admin/peliculas',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminCatalogService>();
          return AdminListViewModel<Movie>(
            (q) => service.fetchMovies(
              query: q.text,
              upcoming: q['upcoming'] == null ? null : q['upcoming'] == 'true',
              page: q.page,
            ),
          )..load();
        },
        child: const AdminMoviesScreen(),
      ),
    ),
    _page('/admin/peliculas/nueva', (s) => _movieEditor(null)),
    _page('/admin/peliculas/:id', (s) => _movieEditor(_id(s, 'id'))),
    _page(
      '/admin/generos',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminCatalogService>();
          return AdminListViewModel<AdminGenre>((q) async => _all(await service.fetchGenres()))
            ..load();
        },
        child: const AdminGenresScreen(),
      ),
    ),
    _page(
      '/admin/eventos',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminScheduleService>();
          return AdminListViewModel<CinemaEvent>((q) => service.fetchEvents(page: q.page))..load();
        },
        child: const AdminEventsScreen(),
      ),
    ),
    _page('/admin/eventos/nuevo', (s) => _eventEditor(null)),
    _page('/admin/eventos/:id', (s) => _eventEditor(_id(s, 'id'))),

    // Operación
    _page(
      '/admin/cines',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminVenueService>();
          return AdminListViewModel<Cinema>((q) async => _all(await service.fetchCinemas()))
            ..load();
        },
        child: const AdminCinemasScreen(),
      ),
    ),
    _page('/admin/cines/nuevo', (s) => _cinemaEditor(null)),
    _page('/admin/cines/:id', (s) => _cinemaEditor(_id(s, 'id'))),
    _page('/admin/cines/:id/salas/nueva', (s) => _roomEditor(cinemaId: _id(s, 'id'))),
    _page('/admin/salas/:id', (s) => _roomEditor(roomId: _id(s, 'id'))),
    _page(
      '/admin/funciones',
      (s) => MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (ctx) {
              final service = ctx.read<AdminScheduleService>();
              return AdminListViewModel<AdminShowtime>(
                (q) => service.fetchShowtimes(
                  cinemaId: int.tryParse(q['cinemaId'] ?? ''),
                  date: q['date'] == null ? null : DateTime.parse(q['date']!),
                  page: q.page,
                ),
              )..load();
            },
          ),
          // Options of the cinema filter.
          ChangeNotifierProvider(
            create: (ctx) =>
                AdminEditorViewModel<List<Cinema>>(ctx.read<AdminVenueService>().fetchCinemas)
                  ..load(),
          ),
        ],
        child: const AdminShowtimesScreen(),
      ),
    ),
    _page('/admin/funciones/nueva', (s) => _showtimeEditor(null)),
    _page('/admin/funciones/:id', (s) => _showtimeEditor(_id(s, 'id'))),
    _page(
      '/admin/reservas',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminPeopleService>();
          return AdminListViewModel<AdminReservation>(
            (q) => service.fetchReservations(
              query: q.text,
              status: switch (q['status']) {
                'confirmed' => ReservationStatus.confirmed,
                'cancelled' => ReservationStatus.cancelled,
                _ => null,
              },
              page: q.page,
            ),
          )..load();
        },
        child: const AdminReservationsScreen(),
      ),
    ),

    // PLUS · control de acceso con QR.
    _page(
      '/admin/accesos',
      (s) => ChangeNotifierProvider(
        create: (ctx) => AccessLogViewModel(ctx.read<DoorService>())..load(),
        child: const AdminAccessScreen(),
      ),
    ),

    // Comunidad
    _page(
      '/admin/usuarios',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminPeopleService>();
          return AdminListViewModel<AdminUser>(
            (q) => service.fetchUsers(query: q.text, role: q['role'], page: q.page),
          )..load();
        },
        child: const AdminUsersScreen(),
      ),
    ),
    _page(
      '/admin/resenas',
      (s) => ChangeNotifierProvider(
        create: (ctx) {
          final service = ctx.read<AdminPeopleService>();
          return AdminListViewModel<AdminReview>(
            (q) => service.fetchReviews(
              query: q.text,
              rating: int.tryParse(q['rating'] ?? ''),
              page: q.page,
            ),
          )..load();
        },
        child: const AdminReviewsScreen(),
      ),
    ),
  ],
);

GoRoute _page(String path, Widget Function(GoRouterState state) build) => GoRoute(
  path: path,
  pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: build(state)),
);

int _id(GoRouterState state, String name) => int.tryParse(state.pathParameters[name] ?? '') ?? 0;

/// A whole (non paginated) list as a single page.
PagedResult<T> _all<T>(List<T> items) =>
    PagedResult(items: items, total: items.length, currentPage: 1, lastPage: 1);

Widget _movieEditor(int? id) => ChangeNotifierProvider(
  create: (ctx) {
    final service = ctx.read<AdminCatalogService>();
    return AdminEditorViewModel<MovieEditorData>(() async {
      final movie = id == null ? null : await service.fetchMovie(id);
      return (movie, await service.fetchGenres());
    });
  },
  child: AdminMovieFormScreen(movieId: id),
);

Widget _cinemaEditor(int? id) => ChangeNotifierProvider(
  create: (ctx) {
    final service = ctx.read<AdminVenueService>();
    return AdminEditorViewModel<Cinema?>(() async => id == null ? null : service.fetchCinema(id));
  },
  child: AdminCinemaFormScreen(key: ValueKey('cinema-$id'), cinemaId: id),
);

Widget _roomEditor({int? roomId, int? cinemaId}) => ChangeNotifierProvider(
  create: (ctx) {
    final service = ctx.read<AdminVenueService>();
    return AdminEditorViewModel<RoomEditorData>(() async {
      if (roomId == null) return (null, await service.fetchCinema(cinemaId!));
      final room = await service.fetchRoom(roomId);
      return (room, room.cinema);
    });
  },
  child: AdminRoomFormScreen(roomId: roomId),
);

Widget _showtimeEditor(int? id) => ChangeNotifierProvider(
  create: (ctx) {
    final schedule = ctx.read<AdminScheduleService>();
    final catalog = ctx.read<AdminCatalogService>();
    final venues = ctx.read<AdminVenueService>();
    return AdminEditorViewModel<ShowtimeEditorData>(() async {
      final results = await Future.wait([catalog.fetchAllMovies(), venues.fetchCinemas()]);
      final showtime = id == null ? null : await schedule.fetchShowtime(id);
      return (showtime, results[0] as List<Movie>, results[1] as List<Cinema>);
    });
  },
  child: AdminShowtimeFormScreen(showtimeId: id),
);

Widget _eventEditor(int? id) => ChangeNotifierProvider(
  create: (ctx) {
    final schedule = ctx.read<AdminScheduleService>();
    final catalog = ctx.read<AdminCatalogService>();
    final venues = ctx.read<AdminVenueService>();
    return AdminEditorViewModel<EventEditorData>(() async {
      final results = await Future.wait([catalog.fetchAllMovies(), venues.fetchCinemas()]);
      final event = id == null ? null : await schedule.fetchEvent(id);
      return (event, results[0] as List<Movie>, results[1] as List<Cinema>);
    });
  },
  child: AdminEventFormScreen(eventId: id),
);
