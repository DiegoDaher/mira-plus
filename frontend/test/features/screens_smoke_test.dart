import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/features/auth/models/auth_user.dart';
import 'package:mira_plus/features/auth/screens/login_screen.dart';
import 'package:mira_plus/features/auth/screens/register_screen.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/cinemas/screens/cinema_detail_screen.dart';
import 'package:mira_plus/features/cinemas/screens/cinemas_screen.dart';
import 'package:mira_plus/features/cinemas/view_models/cinemas_view_model.dart';
import 'package:mira_plus/features/events/screens/event_detail_screen.dart';
import 'package:mira_plus/features/events/screens/events_screen.dart';
import 'package:mira_plus/features/events/view_models/events_view_model.dart';
import 'package:mira_plus/features/favorites/screens/favorites_screen.dart';
import 'package:mira_plus/features/favorites/view_models/favorites_view_model.dart';
import 'package:mira_plus/features/movies/models/movie.dart';
import 'package:mira_plus/features/movies/screens/catalog_screen.dart';
import 'package:mira_plus/features/movies/screens/movie_detail_screen.dart';
import 'package:mira_plus/features/movies/screens/upcoming_screen.dart';
import 'package:mira_plus/features/movies/view_models/catalog_view_model.dart';
import 'package:mira_plus/features/movies/view_models/movie_detail_view_model.dart';
import 'package:mira_plus/features/movies/view_models/upcoming_view_model.dart';
import 'package:mira_plus/features/profile/screens/profile_screen.dart';
import 'package:mira_plus/features/profile/view_models/profile_view_model.dart';
import 'package:mira_plus/features/reservations/screens/my_reservations_screen.dart';
import 'package:mira_plus/features/reservations/screens/reservation_detail_screen.dart';
import 'package:mira_plus/features/reservations/screens/seat_selection_screen.dart';
import 'package:mira_plus/features/reservations/view_models/reservations_view_model.dart';
import 'package:mira_plus/features/reservations/view_models/seat_selection_view_model.dart';
import 'package:mira_plus/features/reservations/widgets/seat_map_view.dart';
import 'package:mira_plus/features/reviews/screens/reviews_feed_screen.dart';
import 'package:mira_plus/features/reviews/view_models/movie_reviews_view_model.dart';
import 'package:mira_plus/features/reviews/view_models/reviews_feed_view_model.dart';
import 'package:mira_plus/features/showtimes/screens/movie_showtimes_screen.dart';
import 'package:mira_plus/features/showtimes/view_models/showtimes_view_model.dart';
import 'package:mira_plus/features/showtimes/widgets/showtimes_panel.dart';
import 'package:provider/provider.dart';

import 'auth/session_view_model_test.dart' show FakeAuthService;
import 'cinemas/cinemas_test.dart' show FakeCinemaService;
import 'events/events_test.dart' show FakeEventService;
import 'favorites/favorites_view_model_test.dart' show FakeFavoriteService, settle, signedIn;
import 'movies/catalog_view_model_test.dart' show FakeMovieService;
import 'movies/movie_model_test.dart' show movieJson;
import 'profile/profile_view_model_test.dart' show FakeGenres, FakeProfileService;
import 'reservations/reservations_test.dart' show FakeReservationService;
import 'reviews/reviews_test.dart' show FakeReviewService;
import 'showtimes/showtimes_test.dart' show FakeShowtimeService;

/// Renders the new screens at phone and desktop widths: any overflow or
/// build error fails the test.
void main() {
  final sizes = {'phone': const Size(390, 844), 'desktop': const Size(1280, 900)};

  Future<void> pump(WidgetTester tester, Size size, Widget child) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: child),
      ),
    );
    await tester.pump();
  }

  for (final entry in sizes.entries) {
    testWidgets('Cartelera con búsqueda renders on ${entry.key}', (tester) async {
      final vm = CatalogViewModel(FakeMovieService(), debounce: Duration.zero);
      await vm.init();
      final favorites = await tester.runAsync(() async {
        final f = FavoritesViewModel(FakeFavoriteService(), await signedIn());
        await settle();
        return f;
      });
      await pump(
        tester,
        entry.value,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: vm),
            ChangeNotifierProvider.value(value: favorites!),
          ],
          child: const CatalogScreen(),
        ),
      );
      expect(find.text('Orden: predeterminado'), findsOneWidget);
      expect(find.byTooltip('Quitar de favoritos'), findsOneWidget, reason: 'Coco is a favorite');

      vm.onQueryChanged('zzz');
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump();
      expect(find.byKey(const Key('catalog-no-results')), findsOneWidget);
      expect(find.text('0 resultados para «zzz»'), findsOneWidget);

      await tester.tap(find.text('Limpiar filtros'));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('catalog-no-results')), findsNothing);
      expect(vm.query, isEmpty);
    });

    testWidgets('Favoritos renders on ${entry.key}', (tester) async {
      final service = FakeFavoriteService();
      final vm = await tester.runAsync(() async {
        final f = FavoritesViewModel(service, await signedIn());
        await settle();
        return f;
      });
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm!, child: const FavoritesScreen()),
      );
      expect(find.text('Mis favoritos'), findsOneWidget);
      expect(find.text('Coco'), findsWidgets);
      expect(find.text('1 película'), findsOneWidget);

      service.stored = [];
      await tester.runAsync(vm.load);
      await tester.pump();
      expect(find.text('Ir a la cartelera'), findsOneWidget);
    });

    testWidgets('Detalle con favorito y reseñas renders on ${entry.key}', (tester) async {
      final movies = FakeMovieService();
      final detail = MovieDetailViewModel(movies, 2);
      final (session, favorites, reviews) = (await tester.runAsync(() async {
        final session = await signedIn();
        final favorites = FavoritesViewModel(FakeFavoriteService(), session);
        await settle();
        final reviews = MovieReviewsViewModel(
          FakeReviewService(),
          session,
          2,
          onChanged: detail.refresh,
        );
        await Future.wait([detail.load(), reviews.load()]);
        return (session, favorites, reviews);
      }))!;
      await pump(
        tester,
        entry.value,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            ChangeNotifierProvider.value(value: favorites),
            ChangeNotifierProvider.value(value: detail),
            ChangeNotifierProvider.value(value: reviews),
          ],
          child: const MovieDetailScreen(),
        ),
      );

      expect(find.text('En favoritos'), findsOneWidget);
      expect(find.text('Reseñas'), findsOneWidget);
      expect(find.text('Publicar reseña'), findsOneWidget);
      expect(find.text('Muy buena'), findsOneWidget);
    });

    testWidgets('Reseñas (feed) renders on ${entry.key}', (tester) async {
      final service = FakeReviewService();
      final (session, vm) = (await tester.runAsync(() async {
        final session = await signedIn();
        final vm = ReviewsFeedViewModel(service, FakeMovieService());
        await vm.init();
        return (session, vm);
      }))!;
      await pump(
        tester,
        entry.value,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            ChangeNotifierProvider.value(value: vm),
          ],
          child: const ReviewsFeedScreen(),
        ),
      );
      expect(find.text('Reseñas de la comunidad'), findsOneWidget);
      expect(find.text('Muy buena'), findsOneWidget);
      expect(find.text('1 reseña'), findsOneWidget);

      service.stored = [];
      await tester.runAsync(vm.load);
      await tester.pump();
      expect(find.text('Ir a la cartelera'), findsOneWidget);
    });

    testWidgets('Estrenos renders on ${entry.key}', (tester) async {
      final service = FakeMovieService()
        ..movies = [
          for (final (id, days) in [(1, 3), (2, 12), (3, 40)])
            Movie.fromJson({
              ...movieJson,
              'id': id,
              'title': 'Película con un título bastante largo $id',
              'isUpcoming': true,
              'trailerUrl': 'https://www.youtube.com/watch?v=x',
              'releaseDate': DateTime.now()
                  .add(Duration(days: days))
                  .toIso8601String()
                  .substring(0, 10),
            }),
        ];
      final vm = UpcomingViewModel(service);
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const UpcomingScreen()),
      );

      expect(find.text('Siguiente estreno'.toUpperCase()), findsOneWidget);
      expect(find.text('Ver trailer'), findsNWidgets(3));
      await tester.pumpWidget(const SizedBox()); // stop countdown timers
    });

    testWidgets('Eventos renders on ${entry.key}', (tester) async {
      final vm = EventsViewModel(FakeEventService());
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const EventsScreen()),
      );
      expect(find.text('Maratón Nolan'), findsWidgets); // title + poster placeholder
      expect(find.text('Función especial'), findsOneWidget); // filter chip
    });

    testWidgets('Detalle de evento renders on ${entry.key}', (tester) async {
      final vm = EventDetailViewModel(FakeEventService(), 1);
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const EventDetailScreen()),
      );
      expect(find.text('Soul'), findsOneWidget);
      expect(find.text('COMIENZA EN'), findsOneWidget);
      await tester.pumpWidget(const SizedBox()); // stop the countdown timer
    });

    testWidgets('Login renders on ${entry.key}', (tester) async {
      final session = SessionViewModel(FakeAuthService());
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: session, child: const LoginScreen()),
      );
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.textContaining('Recordarme', findRichText: true), findsOneWidget);
    });

    testWidgets('Registro renders on ${entry.key}', (tester) async {
      final session = SessionViewModel(FakeAuthService());
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: session, child: const RegisterScreen()),
      );
      await tester.enterText(find.byKey(const ValueKey('register-password')), 'Secreta123!');
      await tester.pump();
      expect(find.text('Crea tu cuenta'), findsOneWidget);
      expect(find.text('FUERTE'), findsOneWidget);
    });

    testWidgets('Perfil renders on ${entry.key}', (tester) async {
      final session = SessionViewModel(FakeAuthService()..stored = null);
      final vm = ProfileViewModel(FakeProfileService(), FakeGenres());
      await vm.load();
      await pump(
        tester,
        entry.value,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            ChangeNotifierProvider.value(value: vm),
          ],
          child: const ProfileScreen(),
        ),
      );

      expect(find.text('Guardar preferencias'), findsOneWidget);
      expect(find.text('Drama'), findsOneWidget);
      expect(const AuthUser(id: 1, email: 'a@b.c', role: 'user').isAdmin, isFalse);
    });

    testWidgets('Cines renders on ${entry.key}', (tester) async {
      final vm = CinemasViewModel(FakeCinemaService());
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const CinemasScreen()),
      );
      expect(find.text('Mira+ Centro'), findsOneWidget);
      expect(find.text('IMAX'), findsNWidgets(2));

      await tester.tap(find.text('Torreón').first);
      await tester.pump();
      expect(find.text('Mira+ Centro'), findsNothing);
    });

    testWidgets('Detalle de cine renders on ${entry.key}', (tester) async {
      final vm = CinemaDetailViewModel(FakeCinemaService(), 1);
      await vm.load();
      final showtimes = ShowtimesViewModel(FakeShowtimeService(), cinemaId: 1);
      await showtimes.load();
      await pump(
        tester,
        entry.value,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: vm),
            ChangeNotifierProvider.value(value: showtimes),
          ],
          child: const CinemaDetailScreen(showtimes: ShowtimesPanel(title: 'Funciones')),
        ),
      );
      expect(find.text('Salas'), findsOneWidget);
      expect(find.text('96 lugares · 24 VIP · 2 accesibles'), findsOneWidget);
      expect(find.text('Funciones'), findsOneWidget);
      expect(find.text('HOY'), findsOneWidget);
      expect(find.text('Quedan 6'), findsOneWidget);
    });

    testWidgets('Funciones de una película renders on ${entry.key}', (tester) async {
      final detail = MovieDetailViewModel(FakeMovieService(), 1);
      await detail.load();
      final showtimes = ShowtimesViewModel(FakeShowtimeService(), movieId: 2);
      await showtimes.load();
      await pump(
        tester,
        entry.value,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: detail),
            ChangeNotifierProvider.value(value: showtimes),
          ],
          child: const MovieShowtimesScreen(backPath: '/cartelera/1'),
        ),
      );
      expect(find.text('Mira+ Centro'), findsOneWidget);
      expect(find.text('Mira+ Paseo'), findsOneWidget);
      expect(find.text('MAÑANA'), findsOneWidget);
    });

    testWidgets('Selección de asientos renders on ${entry.key}', (tester) async {
      final service = FakeReservationService();
      final vm = SeatSelectionViewModel(service, 1);
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const SeatSelectionScreen()),
      );
      expect(find.text('PANTALLA'), findsOneWidget);
      expect(find.text('ELIGE TUS ASIENTOS'), findsOneWidget);

      Finder seat(String label) =>
          find.byWidgetPredicate((w) => w is SeatButton && w.seat.label == label);
      await tester.tap(seat('B1'));
      await tester.tap(seat('C2'));
      await tester.pump();
      expect(vm.selected.map((s) => s.label), ['B1', 'C2']);
      expect(find.textContaining('\$230'), findsWidgets);

      service.stolen = {'C2'};
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('seat-notice')), findsOneWidget);
      expect(vm.selected.map((s) => s.label), ['B1']);
    });

    testWidgets('Boleto recién reservado renders on ${entry.key}', (tester) async {
      final vm = ReservationDetailViewModel(FakeReservationService(), 7);
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const ReservationDetailScreen(isNew: true)),
      );
      expect(find.text('¡Listo! Tu reserva está confirmada'), findsOneWidget);
      expect(find.byKey(const Key('ticket-code')), findsOneWidget);
      expect(find.text('B1, C2'), findsOneWidget);
    });

    testWidgets('Mis reservas renders and cancels on ${entry.key}', (tester) async {
      final service = FakeReservationService();
      final vm = MyReservationsViewModel(service);
      await vm.load();
      await pump(
        tester,
        entry.value,
        ChangeNotifierProvider.value(value: vm, child: const MyReservationsScreen()),
      );
      expect(find.text('MP-7F3K2'), findsOneWidget);
      expect(find.text('CONFIRMADA'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Cancelar esta reserva?'), findsOneWidget);
      await tester.tap(find.text('Sí, cancelar'));
      await tester.pumpAndSettle();
      expect(service.cancelled, [7]);
      expect(find.text('Aún no tienes reservas próximas.'), findsOneWidget);
    });
  }
}
