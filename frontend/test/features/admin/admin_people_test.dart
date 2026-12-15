import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/features/admin/models/admin_models.dart';
import 'package:mira_plus/features/admin/screens/admin_people_screens.dart';
import 'package:mira_plus/features/admin/services/admin_people_service.dart';
import 'package:mira_plus/features/admin/view_models/admin_view_models.dart';
import 'package:mira_plus/features/auth/models/auth_user.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:provider/provider.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;
import '../reservations/reservations_test.dart' show reservationJson;
import '../reviews/reviews_test.dart' show reviewJson;

Map<String, dynamic> userJson(int id, String role, {String name = 'Ana'}) => {
  'id': id,
  'email': '$name@miraplus.test'.toLowerCase(),
  'fullName': name,
  'role': role,
  'lastLoginAt': null,
  'createdAt': '2026-12-01T20:00:00.000+00:00',
  'reservationsCount': 3,
  'reviewsCount': 1,
};

class FakePeople extends Fake implements AdminPeopleService {
  final calls = <String>[];
  ApiException? failWith;

  @override
  Future<AdminUser> updateRole(int id, String role) async {
    calls.add('role $id $role');
    if (failWith != null) throw failWith!;
    return AdminUser.fromJson(userJson(id, role));
  }

  @override
  Future<void> cancelReservation(int id) async {
    calls.add('cancel $id');
    if (failWith != null) throw failWith!;
  }

  @override
  Future<void> deleteReview(int id) async => calls.add('delete $id');
}

PagedResult<T> page<T>(List<T> items) =>
    PagedResult(items: items, total: items.length, currentPage: 1, lastPage: 1);

void main() {
  late FakePeople people;
  setUp(() => people = FakePeople());

  Future<void> pump<T>(
    WidgetTester tester,
    AdminListViewModel<T> vm,
    Widget screen, {
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = FakeAuthService()..stored = AuthUser.fromJson(userJson(1, 'admin', name: 'Admin'));
    final session = SessionViewModel(auth);
    await session.restore();
    await vm.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AdminPeopleService>.value(value: people),
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider.value(value: vm),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(390, 844), Size(1280, 900)]) {
    testWidgets('users: my own row cannot change its role (${size.width.toInt()} px)', (
      tester,
    ) async {
      final vm = AdminListViewModel<AdminUser>(
        (q) async => page([
          AdminUser.fromJson(userJson(1, 'admin', name: 'Admin')),
          AdminUser.fromJson(userJson(2, 'user', name: 'Beto')),
        ]),
      );
      await pump(tester, vm, const AdminUsersScreen(), size: size);
      expect(find.text('Admin (tú)'), findsOneWidget);
      expect(find.byTooltip('Hacer admin'), findsOneWidget);
      expect(find.byTooltip('Quitar admin'), findsNothing);
    });
  }

  testWidgets('users: promoting asks first and calls the API', (tester) async {
    final vm = AdminListViewModel<AdminUser>(
      (q) async => page([AdminUser.fromJson(userJson(2, 'user', name: 'Beto'))]),
    );
    await pump(tester, vm, const AdminUsersScreen());
    await tester.tap(find.byTooltip('Hacer admin'));
    await tester.pumpAndSettle();
    expect(find.text('¿Hacer administrador?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hacer admin'));
    await tester.pumpAndSettle();
    expect(people.calls, ['role 2 admin']);
    expect(find.text('Ahora es administrador'), findsOneWidget);
  });

  testWidgets('reservations: only upcoming confirmed ones can be cancelled', (tester) async {
    final vm = AdminListViewModel<AdminReservation>(
      (q) async => page([
        AdminReservation.fromJson({
          ...reservationJson(),
          'user': {'id': 5, 'fullName': 'Beto', 'email': 'beto@miraplus.test'},
        }),
        AdminReservation.fromJson({
          ...reservationJson(id: 8, status: 'cancelled'),
          'user': {'id': 5, 'email': 'beto@miraplus.test'},
        }),
      ]),
    );
    await pump(tester, vm, const AdminReservationsScreen());
    expect(find.text('Cancelada'), findsOneWidget);
    expect(find.byTooltip('Cancelar reserva'), findsOneWidget);

    people.failWith = const ApiException('Esta reserva ya estaba cancelada', statusCode: 409);
    await tester.tap(find.byTooltip('Cancelar reserva'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar reserva'));
    await tester.pumpAndSettle();
    expect(people.calls, ['cancel 7']);
    expect(find.text('Esta reserva ya estaba cancelada'), findsOneWidget);
  });

  testWidgets('reviews: shows the author email and deletes after confirming', (tester) async {
    final vm = AdminListViewModel<AdminReview>(
      (q) async => page([
        AdminReview.fromJson({
          ...reviewJson(comment: 'Spoiler total'),
          'user': {'id': 2, 'fullName': 'Luis', 'email': 'luis@miraplus.test'},
        }),
      ]),
    );
    await pump(tester, vm, const AdminReviewsScreen(), size: const Size(390, 844));
    expect(find.textContaining('luis@miraplus.test'), findsOneWidget);
    await tester.tap(find.byTooltip('Eliminar reseña'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(people.calls, ['delete 10']);
    expect(find.text('Reseña eliminada'), findsOneWidget);
  });
}
