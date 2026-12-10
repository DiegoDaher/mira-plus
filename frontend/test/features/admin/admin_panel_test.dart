import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/router/app_modules.dart';
import 'package:mira_plus/core/router/app_router.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/admin/models/admin_models.dart';
import 'package:mira_plus/features/admin/models/admin_section.dart';
import 'package:mira_plus/features/admin/screens/admin_overview_screen.dart';
import 'package:mira_plus/features/admin/services/admin_people_service.dart';
import 'package:mira_plus/features/admin/view_models/admin_view_models.dart';
import 'package:mira_plus/features/admin/widgets/admin_shell.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/reservations/models/reservation.dart';
import 'package:provider/provider.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;

Map<String, dynamic> statsJson() => {
  'totals': {
    'movies': 24,
    'upcomingMovies': 6,
    'cinemas': 3,
    'rooms': 7,
    'users': 40,
    'admins': 1,
    'upcomingShowtimes': 180,
  },
  'today': {'showtimes': 28, 'reservations': 5, 'revenue': 610.5},
  'occupancy': {'seatsOffered': 1000, 'seatsTaken': 125, 'rate': 0.125},
  'salesByDay': [
    for (var d = 3; d <= 9; d++) {'date': '2026-12-0$d', 'reservations': d, 'revenue': d * 100},
  ],
  'topMovies': [
    {'id': 1, 'title': 'Dune: Parte Dos', 'posterUrl': null, 'seats': 42},
  ],
};

class FakeAdminPeopleService extends Fake implements AdminPeopleService {
  ApiException? failWith;

  @override
  Future<AdminStats> fetchStats() async {
    if (failWith != null) throw failWith!;
    return AdminStats.fromJson(statsJson());
  }
}

void main() {
  group('sessionRedirect · admin', () {
    test('a non-admin is sent to the billboard; an admin gets in', () {
      expect(sessionRedirect(SessionState.authenticated, Uri.parse('/admin')), '/cartelera');
      expect(
        sessionRedirect(SessionState.authenticated, Uri.parse('/admin/peliculas/3')),
        '/cartelera',
      );
      expect(
        sessionRedirect(SessionState.authenticated, Uri.parse('/admin'), isAdmin: true),
        isNull,
      );
    });

    test('a guest goes to the login first and comes back', () {
      expect(
        sessionRedirect(SessionState.guest, Uri.parse('/admin/usuarios')),
        '/login?from=%2Fadmin%2Fusuarios',
      );
    });

    test('"Administración" is only listed for admins', () {
      expect(visibleModules(isAdmin: false).map((m) => m.path), isNot(contains('/admin')));
      expect(visibleModules(isAdmin: true).map((m) => m.path), contains('/admin'));
    });
  });

  group('AdminSection', () {
    test('maps any location to its section', () {
      expect(AdminSection.of('/admin'), AdminSection.overview);
      expect(AdminSection.of('/admin/peliculas/nueva'), AdminSection.movies);
      expect(AdminSection.of('/admin/salas/4'), AdminSection.cinemas);
      expect(AdminSection.of('/admin/resenas'), AdminSection.reviews);
    });
  });

  group('RoomLayout', () {
    test('types seats by VIP rows and accessible seats, and counts them', () {
      const layout = RoomLayout.standard;
      expect(layout.total, 96);
      expect(layout.typeOf('G', 5), SeatType.vip);
      expect(layout.typeOf('A', 1), SeatType.accessible);
      expect(layout.count(SeatType.vip), 24);
      expect(layout.count(SeatType.accessible), 2);
    });

    test('shrinking drops VIP rows and accessible seats that no longer exist', () {
      final smaller = RoomLayout.standard.copyWith(rows: 6, seatsPerRow: 10);
      expect(smaller.vipRows, isEmpty);
      expect(smaller.accessibleSeats, ['A1']);
      expect(smaller.toggleVipRow('F').vipRows, ['F']);
      expect(smaller.toggleAccessible('A1').accessibleSeats, isEmpty);
    });
  });

  group('AdminOverviewViewModel', () {
    test('loads the stats', () async {
      final vm = AdminOverviewViewModel(FakeAdminPeopleService());
      await vm.load();
      expect(vm.status, ViewStatus.ready);
      expect(vm.stats!.total('movies'), 24);
      expect(vm.stats!.weekRevenue, 4200);
      expect(vm.stats!.occupancy, 0.125);
    });

    test('shows the API error', () async {
      final service = FakeAdminPeopleService()
        ..failWith = const ApiException('No tienes permisos', statusCode: 403);
      final vm = AdminOverviewViewModel(service);
      await vm.load();
      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, 'No tienes permisos');
    });
  });

  group('AdminListViewModel', () {
    test('searches, pages and reports a 409 of a row action', () async {
      final queries = <AdminListQuery>[];
      final vm = AdminListViewModel<int>((q) async {
        queries.add(q);
        return PagedResult(
          items: [q.page * 10 + 1, q.page * 10 + 2],
          total: 4,
          currentPage: q.page,
          lastPage: 2,
        );
      });
      await vm.load();
      expect(vm.items, [11, 12]);
      expect(vm.hasMore, isTrue);
      await vm.loadMore();
      expect(vm.items, [11, 12, 21, 22]);
      expect(vm.hasMore, isFalse);

      await vm.search('dune');
      expect(queries.last.text, 'dune');
      expect(queries.last.page, 1);

      final message = await vm.runAction(11, () async {
        throw const ApiException('Tiene reservas confirmadas', statusCode: 409);
      });
      expect(message, 'Tiene reservas confirmadas');
      expect(vm.busy, isEmpty);
    });

    test('an empty result is "empty"', () async {
      final vm = AdminListViewModel<int>(
        (q) async => const PagedResult(items: [], total: 0, currentPage: 1, lastPage: 1),
      );
      await vm.load();
      expect(vm.status, ViewStatus.empty);
    });
  });

  group('AdminEditorViewModel', () {
    test('a 422 becomes one error per field and shakes the card', () async {
      final vm = AdminEditorViewModel<String>(() async => 'película');
      await vm.load();
      expect(vm.data, 'película');

      final result = await vm.save<int>(() async {
        throw const ApiException(
          'Validation failure',
          statusCode: 422,
          errors: [
            FieldError(field: 'title', message: 'El título es obligatorio'),
            FieldError(field: 'genreIds.0', message: 'El género no existe'),
          ],
        );
      });
      expect(result, isNull);
      expect(vm.fieldErrors, {
        'title': 'El título es obligatorio',
        'genreIds': 'El género no existe',
      });
      expect(vm.shakes, 1);
      vm.clearFieldError('title');
      expect(vm.fieldErrors.keys, ['genreIds']);
    });

    test('a 409 on delete keeps the reason', () async {
      final vm = AdminEditorViewModel<String>(() async => 'x');
      final deleted = await vm.delete(() async {
        throw const ApiException('No se puede eliminar: tiene 2 reservas', statusCode: 409);
      });
      expect(deleted, isFalse);
      expect(vm.errorMessage, contains('2 reservas'));
    });
  });

  group('AdminOverviewScreen', () {
    for (final size in const [Size(390, 844), Size(1280, 900)]) {
      testWidgets('renders inside the admin shell at ${size.width.toInt()} px', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final vm = AdminOverviewViewModel(FakeAdminPeopleService());
        await vm.load();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => SessionViewModel(FakeAuthService())),
              ChangeNotifierProvider.value(value: vm),
            ],
            child: MaterialApp(
              theme: AppTheme.dark,
              home: const AdminShell(location: '/admin', child: AdminOverviewScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Resumen'), findsWidgets);
        expect(find.text('Funciones hoy'), findsOneWidget);
        expect(find.text('Dune: Parte Dos'), findsOneWidget);
        expect(find.text('13%'), findsOneWidget);
      });
    }
  });
}
