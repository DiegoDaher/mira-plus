import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/notifications/models/app_notification.dart';
import 'package:mira_plus/features/notifications/screens/notifications_screen.dart';
import 'package:mira_plus/features/notifications/services/notification_service.dart';
import 'package:mira_plus/features/notifications/view_models/notifications_view_model.dart';
import 'package:provider/provider.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;
import '../favorites/favorites_view_model_test.dart' show settle, signedIn;

final clock = DateTime(2026, 12, 11, 18);

Map<String, dynamic> noticeJson(int id, {String type = 'event', DateTime? at, bool read = false}) =>
    {
      'id': id,
      'type': type,
      'title': 'Aviso $id',
      'body': 'Cuerpo del aviso $id.',
      'link': '/eventos/$id',
      'refId': id,
      'createdAt': (at ?? clock).toUtc().toIso8601String(),
      'readAt': read ? clock.toUtc().toIso8601String() : null,
    };

class FakeNotificationService extends Fake implements NotificationService {
  List<AppNotification> stored = [
    AppNotification.fromJson(noticeJson(1, type: 'reservation')),
    AppNotification.fromJson(
      noticeJson(2, type: 'release', at: clock.subtract(const Duration(days: 2))),
    ),
    AppNotification.fromJson(
      noticeJson(3, at: clock.subtract(const Duration(days: 3)), read: true),
    ),
  ];
  ApiException? failWith;
  final List<String> calls = [];

  @override
  Future<List<AppNotification>> fetch({int perPage = 50}) async {
    calls.add('fetch');
    if (failWith != null) throw failWith!;
    return List.of(stored);
  }

  @override
  Future<int> unreadCount() async => stored.where((n) => !n.isRead).length;

  @override
  Future<void> markRead(int id) async {
    calls.add('read $id');
    if (failWith != null) throw failWith!;
  }

  @override
  Future<void> markAllRead() async {
    calls.add('read-all');
    if (failWith != null) throw failWith!;
  }

  @override
  Future<void> remove(int id) async {
    calls.add('remove $id');
    if (failWith != null) throw failWith!;
  }
}

Future<NotificationsViewModel> loaded(FakeNotificationService service) async {
  final vm = NotificationsViewModel(service, await signedIn(), clock: () => clock);
  await settle();
  await settle();
  return vm;
}

void main() {
  test('guests have no avisos and nothing is requested', () async {
    final service = FakeNotificationService();
    final session = SessionViewModel(FakeAuthService());
    await session.restore();
    final vm = NotificationsViewModel(service, session);
    await settle();
    expect(vm.status, ViewStatus.initial);
    expect(vm.unread, 0);
    expect(service.calls, isEmpty);
  });

  test('loads on login, counts unread and groups Hoy / Anteriores', () async {
    final vm = await loaded(FakeNotificationService());
    expect(vm.status, ViewStatus.ready);
    expect(vm.unread, 2);
    expect(vm.today.map((n) => n.id), [1]);
    expect(vm.earlier.map((n) => n.id), [2, 3]);
  });

  test('markRead is optimistic and rolls back when the API fails', () async {
    final service = FakeNotificationService();
    final vm = await loaded(service);

    expect(await vm.markRead(vm.items.first), isNull);
    expect(vm.unread, 1);
    expect(vm.items.first.isRead, isTrue);
    expect(service.calls, contains('read 1'));

    service.failWith = const ApiException('Sin conexión');
    final error = await vm.markRead(vm.items[1]);
    expect(error, 'Sin conexión');
    expect(vm.unread, 1, reason: 'rolled back');
    expect(vm.items[1].isRead, isFalse);
  });

  test('markAllRead and remove', () async {
    final service = FakeNotificationService();
    final vm = await loaded(service);

    await vm.remove(vm.items.first);
    expect(vm.items.map((n) => n.id), [2, 3]);
    expect(vm.unread, 1);

    await vm.markAllRead();
    expect(vm.unread, 0);
    expect(vm.items.every((n) => n.isRead), isTrue);
    expect(service.calls, containsAll(['remove 1', 'read-all']));
  });

  test('logout clears the avisos', () async {
    final auth = FakeAuthService();
    await auth.login(email: 'ana@mira.test', password: 'x');
    final session = SessionViewModel(auth);
    await session.restore();
    final vm = NotificationsViewModel(FakeNotificationService(), session, clock: () => clock);
    await settle();
    await settle();
    expect(vm.items, isNotEmpty);

    await session.logout();
    await settle();
    expect(vm.items, isEmpty);
    expect(vm.unread, 0);
  });

  final sizes = {'phone': const Size(390, 844), 'desktop': const Size(1280, 900)};
  for (final entry in sizes.entries) {
    testWidgets('Avisos renders, opens a link and deletes on ${entry.key}', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = FakeNotificationService();
      final vm = (await tester.runAsync(() => loaded(service)))!;
      final router = GoRouter(
        initialLocation: '/avisos',
        routes: [
          GoRoute(
            path: '/avisos',
            builder: (_, _) => const Scaffold(body: NotificationsScreen()),
          ),
          GoRoute(
            path: '/eventos/:id',
            builder: (_, s) => Text('evento ${s.pathParameters['id']}'),
          ),
        ],
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: vm,
          child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
        ),
      );
      await tester.pump();

      expect(find.text('HOY'), findsOneWidget);
      expect(find.text('ANTERIORES'), findsOneWidget);
      expect(find.text('2 sin leer'), findsOneWidget);
      expect(find.byKey(const ValueKey('notice-unread-1')), findsOneWidget);

      await tester.drag(find.byKey(const ValueKey('notice-2')), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Aviso 2'), findsNothing);
      expect(find.text('1 sin leer'), findsOneWidget);

      await tester.tap(find.text('Aviso 1'));
      await tester.pumpAndSettle();
      expect(find.text('evento 1'), findsOneWidget);
      expect(vm.unread, 0);
      expect(service.calls, containsAll(['remove 2', 'read 1']));
    });
  }

  testWidgets('empty state invites to see the estrenos', (tester) async {
    final service = FakeNotificationService()..stored = [];
    final vm = (await tester.runAsync(() => loaded(service)))!;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: NotificationsScreen()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Estás al día.'), findsOneWidget);
    expect(find.text('Ver estrenos'), findsOneWidget);
  });
}
