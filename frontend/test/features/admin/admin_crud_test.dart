import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/features/admin/models/admin_models.dart';
import 'package:mira_plus/features/admin/screens/admin_cinemas_screens.dart';
import 'package:mira_plus/features/admin/screens/admin_movies_screens.dart';
import 'package:mira_plus/features/admin/screens/admin_schedule_screens.dart';
import 'package:mira_plus/features/admin/services/admin_catalog_service.dart';
import 'package:mira_plus/features/admin/services/admin_schedule_service.dart';
import 'package:mira_plus/features/admin/services/admin_venue_service.dart';
import 'package:mira_plus/features/admin/view_models/admin_view_models.dart';
import 'package:mira_plus/features/cinemas/models/cinema.dart';
import 'package:mira_plus/features/movies/models/movie.dart';
import 'package:provider/provider.dart';

import '../cinemas/cinemas_test.dart' show cinemaJson;
import '../movies/movie_model_test.dart' show movieJson;
import '../showtimes/showtimes_test.dart' show showtimeJson;

final genres = [
  AdminGenre.fromJson({'id': 1, 'name': 'Drama', 'slug': 'drama', 'moviesCount': 3}),
  AdminGenre.fromJson({'id': 2, 'name': 'Animación', 'slug': 'animacion', 'moviesCount': 0}),
];

AdminRoom roomJson({int upcoming = 0}) => AdminRoom.fromJson({
  'id': 11,
  'name': 'Sala 1',
  'format': 'IMAX',
  'cinema': cinemaJson(),
  'upcomingShowtimes': upcoming,
  'layout': {
    'rows': 5,
    'seatsPerRow': 8,
    'vipRows': ['E'],
    'accessibleSeats': ['A1'],
  },
});

class FakeAdminCatalogService extends Fake implements AdminCatalogService {
  Map<String, dynamic>? lastBody;
  ApiException? failWith;

  @override
  Future<List<AdminGenre>> fetchGenres() async => genres;

  @override
  Future<Movie> fetchMovie(int id) async => Movie.fromJson(movieJson);

  @override
  Future<Movie> saveMovie(Map<String, dynamic> body, {int? id}) async {
    lastBody = body;
    if (failWith != null) throw failWith!;
    return Movie.fromJson(movieJson);
  }

  @override
  Future<void> deleteGenre(int id) async {
    if (failWith != null) throw failWith!;
  }
}

class FakeAdminVenueService extends Fake implements AdminVenueService {
  @override
  Future<Cinema> fetchCinema(int id) async => Cinema.fromJson(cinemaJson(detail: true));

  @override
  Future<AdminRoom> fetchRoom(int id) async => roomJson(upcoming: 3);
}

class FakeAdminScheduleService extends Fake implements AdminScheduleService {}

Future<void> pumpPage(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AdminCatalogService>.value(value: catalog),
        Provider<AdminVenueService>.value(value: FakeAdminVenueService()),
        Provider<AdminScheduleService>.value(value: FakeAdminScheduleService()),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

late FakeAdminCatalogService catalog;

void main() {
  setUp(() => catalog = FakeAdminCatalogService());

  const sizes = [Size(390, 844), Size(1280, 900)];

  for (final size in sizes) {
    final w = size.width.toInt();

    testWidgets('movie editor fills the form and lists genres at $w px', (tester) async {
      await pumpPage(
        tester,
        size,
        ChangeNotifierProvider(
          create: (_) => AdminEditorViewModel<MovieEditorData>(
            () async => (Movie.fromJson(movieJson), genres),
          ),
          child: const AdminMovieFormScreen(movieId: 1),
        ),
      );
      expect(find.text('Datos de la película'), findsOneWidget);
      expect(find.text('Drama'), findsOneWidget);
      expect(find.text('Guardar cambios'), findsOneWidget);
      expect(find.text('Eliminar'), findsOneWidget);
    });

    testWidgets('room editor previews the layout and locks it with showtimes at $w px', (
      tester,
    ) async {
      final room = roomJson(upcoming: 3);
      await pumpPage(
        tester,
        size,
        ChangeNotifierProvider(
          create: (_) => AdminEditorViewModel<RoomEditorData>(() async => (room, room.cinema)),
          child: const AdminRoomFormScreen(roomId: 11),
        ),
      );
      expect(find.text('40 asientos'), findsOneWidget);
      expect(find.text('8 VIP'), findsOneWidget);
      expect(find.text('Mapa bloqueado'), findsOneWidget);
      expect(find.text('PANTALLA'), findsOneWidget);
    });

    testWidgets('showtimes list renders with reservations badge at $w px', (tester) async {
      final list = AdminListViewModel<AdminShowtime>(
        (q) async => PagedResult(
          items: [
            AdminShowtime.fromJson({...showtimeJson(), 'reservationsCount': 2}),
          ],
          total: 1,
          currentPage: 1,
          lastPage: 1,
        ),
      );
      await list.load();
      final cinemas = AdminEditorViewModel<List<Cinema>>(
        () async => [Cinema.fromJson(cinemaJson())],
      );
      await cinemas.load();
      await pumpPage(
        tester,
        size,
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: list),
            ChangeNotifierProvider.value(value: cinemas),
          ],
          child: const AdminShowtimesScreen(),
        ),
      );
      expect(find.text('1 función'), findsOneWidget);
      expect(find.text('2 reservas'), findsOneWidget);
    });
  }

  testWidgets('a 422 from the API marks the field and shows the banner', (tester) async {
    catalog.failWith = const ApiException(
      'Validation failure',
      statusCode: 422,
      errors: [FieldError(field: 'posterUrl', message: 'El póster debe ser una URL válida')],
    );
    await pumpPage(
      tester,
      const Size(1280, 1600),
      ChangeNotifierProvider(
        create: (_) =>
            AdminEditorViewModel<MovieEditorData>(() async => (Movie.fromJson(movieJson), genres)),
        child: const AdminMovieFormScreen(movieId: 1),
      ),
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(catalog.lastBody?['title'], movieJson['title']);
    expect(find.text('El póster debe ser una URL válida'), findsOneWidget);
    expect(find.text('Revisa los campos marcados.'), findsOneWidget);
  });

  testWidgets('deleting a genre in use shows the 409 reason', (tester) async {
    catalog.failWith = const ApiException(
      'No se puede eliminar «Drama»: 3 películas lo usan',
      statusCode: 409,
    );
    final list = AdminListViewModel<AdminGenre>(
      (q) async => PagedResult(items: genres, total: 2, currentPage: 1, lastPage: 1),
    );
    await list.load();
    await pumpPage(
      tester,
      const Size(1280, 900),
      ChangeNotifierProvider.value(value: list, child: const AdminGenresScreen()),
    );
    await tester.tap(find.byTooltip('En uso'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('No se puede eliminar «Drama»: 3 películas lo usan'), findsOneWidget);
  });
}
