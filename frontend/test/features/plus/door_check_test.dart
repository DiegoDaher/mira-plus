import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/features/auth/models/auth_user.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/plus/models/door_check.dart';
import 'package:mira_plus/features/plus/screens/admin_access_screen.dart';
import 'package:mira_plus/features/plus/screens/door_check_screen.dart';
import 'package:mira_plus/features/plus/screens/plus_screen.dart';
import 'package:mira_plus/features/plus/services/door_service.dart';
import 'package:mira_plus/features/plus/view_models/door_check_view_model.dart';
import 'package:mira_plus/features/plus/view_models/ticket_wallet_view_model.dart';
import 'package:mira_plus/features/plus/widgets/door_scanner.dart';
import 'package:provider/provider.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;
import '../favorites/favorites_view_model_test.dart' show settle, signedIn;
import '../reservations/reservations_test.dart' show reservationJson;
import '../showtimes/showtimes_test.dart' show showtimeJson;
import 'digital_ticket_test.dart' show FakeTicketService, MemoryWalletStore;

Map<String, dynamic> doorJson({String result = 'valid', String? checkedInAt}) => {
  'result': result,
  'message': result == 'valid'
      ? 'Entrada registrada. ¡Disfruta la función!'
      : 'Este boleto ya se usó',
  'checkedInAt': checkedInAt,
  'checkedInByName': checkedInAt == null ? null : 'Admin Mira+',
  'reservation': {
    ...reservationJson(),
    'user': {'id': 2, 'fullName': 'Usuario Demo'},
  },
};

const qr = 'MP1.7.MP-7F3K2.sssssssssssssssssssssssssssssssssssssssssss';

const usedError = ApiException(
  'Este boleto ya se usó: entró a las 18:05',
  statusCode: 409,
  errors: [FieldError(field: 'token', rule: 'already_used', message: 'Este boleto ya se usó')],
);

class FakeDoorService extends Fake implements DoorService {
  final calls = <String>[];
  String previewResult = 'valid';
  ApiException? checkInError;
  ApiException? verifyError;

  @override
  Future<DoorCheck> verify({String? token, String? code}) async {
    calls.add('verify ${token ?? code}');
    if (verifyError != null) throw verifyError!;
    return DoorCheck.fromJson(doorJson(result: previewResult));
  }

  @override
  Future<DoorCheck> checkIn({String? token, String? code}) async {
    calls.add('checkIn ${token ?? code}');
    if (checkInError != null) throw checkInError!;
    return DoorCheck.fromJson(doorJson(checkedInAt: '2030-01-10T00:35:00.000+00:00'));
  }

  @override
  Future<List<ShowtimeAttendance>> fetchAttendance(DateTime day) async {
    calls.add('attendance ${day.day}');
    return [
      ShowtimeAttendance.fromJson({
        ...showtimeJson(),
        'reservationsCount': 3,
        'checkedInCount': 1,
        'seatsSold': 6,
        'seatsCheckedIn': 2,
      }),
    ];
  }

  @override
  Future<PagedResult<TicketScanEntry>> fetchScans({
    DateTime? day,
    ScanResult? result,
    int? showtimeId,
    int page = 1,
  }) async {
    calls.add('scans ${result?.apiValue}');
    final all = [
      TicketScanEntry.fromJson({
        'id': 1,
        'result': 'valid',
        'method': 'qr',
        'createdAt': '2030-01-10T00:35:00.000+00:00',
        'scanner': {'id': 1, 'fullName': 'Admin Mira+'},
        'reservation': {
          ...reservationJson(),
          'user': {'id': 2, 'fullName': 'Usuario Demo'},
        },
      }),
      TicketScanEntry.fromJson({
        'id': 2,
        'result': 'invalid',
        'method': 'code',
        'createdAt': '2030-01-10T00:40:00.000+00:00',
        'scanner': {'id': 1, 'fullName': 'Admin Mira+'},
        'reservation': null,
      }),
    ];
    final items = result == null ? all : all.where((s) => s.result == result).toList();
    return PagedResult(items: items, total: items.length, currentPage: 1, lastPage: 1);
  }
}

/// A "camera" with a button that reads [qr].
class FakeScanner implements DoorScanner {
  @override
  Widget build(BuildContext context, ValueChanged<String> onDetect) => Center(
    child: TextButton(
      key: const Key('fake-scan'),
      onPressed: () => onDetect(qr),
      child: const Text('Simular lectura'),
    ),
  );
}

void main() {
  group('models', () {
    test('a door check reads the buyer and the result', () {
      final check = DoorCheck.fromJson(doorJson());
      expect(check.canEnter, isTrue);
      expect(check.buyerName, 'Usuario Demo');
      expect(check.reservation.code, 'MP-7F3K2');
    });

    test('rejections come from the status and the rule of errors[0]', () {
      expect(DoorRejection.fromApi(usedError).result, ScanResult.alreadyUsed);

      final early = DoorRejection.fromApi(
        const ApiException(
          'Los datos enviados no son válidos',
          statusCode: 422,
          errors: [FieldError(field: 'token', rule: 'too_early', message: 'Todavía no abre')],
        ),
      );
      expect(early.result, ScanResult.tooEarly);
      expect(early.message, 'Todavía no abre');

      final unknown = DoorRejection.fromApi(
        const ApiException('No existe una reserva con el código MP-ZZZZZ', statusCode: 404),
      );
      expect(unknown.result, ScanResult.invalid);
      expect(unknown.message, contains('MP-ZZZZZ'));
    });
  });

  group('DoorCheckViewModel', () {
    test('scan → preview → «Registrar entrada» → entered', () async {
      final service = FakeDoorService();
      final vm = DoorCheckViewModel(service);

      await vm.onScanned(qr);
      expect(vm.state, DoorState.ready);
      expect(service.calls, ['verify $qr']);

      await vm.confirm();
      expect(vm.state, DoorState.entered);
      expect(vm.enteredCount, 1);
      expect(service.calls.last, 'checkIn $qr');
    });

    test('the same QR read again right away is ignored; later it counts', () async {
      var now = DateTime(2030);
      final service = FakeDoorService();
      final vm = DoorCheckViewModel(service, clock: () => now);

      await vm.onScanned(qr);
      vm.reset();
      await vm.onScanned(qr);
      expect(service.calls, hasLength(1));

      now = now.add(const Duration(seconds: 5));
      await vm.onScanned(qr);
      expect(service.calls, hasLength(2));
    });

    test('with «Registrar al escanear» the scan records the entry directly', () async {
      final service = FakeDoorService();
      final vm = DoorCheckViewModel(service)..setAutoCheckIn(true);

      await vm.onScanned(qr);

      expect(service.calls, ['checkIn $qr']);
      expect(vm.state, DoorState.entered);
    });

    test('a ticket already used is rejected with the API message', () async {
      final service = FakeDoorService()..checkInError = usedError;
      final vm = DoorCheckViewModel(service)..setAutoCheckIn(true);

      await vm.onScanned(qr);

      expect(vm.state, DoorState.rejected);
      expect(vm.rejection!.result, ScanResult.alreadyUsed);
      expect(vm.rejection!.message, contains('18:05'));
      expect(vm.enteredCount, 0);
    });

    test('a preview that cannot enter is shown as rejected', () async {
      final service = FakeDoorService()..previewResult = 'already_used';
      final vm = DoorCheckViewModel(service);

      await vm.submitCode('mp-7f3k2');

      expect(service.calls, ['verify mp-7f3k2']);
      expect(vm.state, DoorState.rejected);
      expect(vm.rejection!.result, ScanResult.alreadyUsed);
    });
  });

  group('AccessLogViewModel', () {
    test('loads attendance and log; filters by result and day', () async {
      final service = FakeDoorService();
      final vm = AccessLogViewModel(service, clock: () => DateTime(2030, 1, 10, 20));

      await vm.load();
      expect(vm.attendance.single.progress, closeTo(2 / 6, 0.001));
      expect(vm.scans, hasLength(2));
      expect(vm.isToday, isTrue);

      await vm.setResult(ScanResult.invalid);
      expect(vm.scans.single.reservation, isNull);

      await vm.setDaysAgo(1);
      expect(vm.isToday, isFalse);
      expect(service.calls, contains('attendance 9'));
    });
  });

  group('screens', () {
    Future<void> pump(WidgetTester tester, Widget child, Size size) async {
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

    for (final size in [const Size(390, 844), const Size(1280, 900)]) {
      testWidgets('Validar entrada: scan, confirm and scan the next one ($size)', (tester) async {
        final vm = DoorCheckViewModel(FakeDoorService());
        await pump(
          tester,
          MultiProvider(
            providers: [
              Provider<DoorScanner>.value(value: FakeScanner()),
              ChangeNotifierProvider.value(value: vm),
            ],
            child: const DoorCheckScreen(),
          ),
          size,
        );
        expect(find.text('Listo para escanear'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('fake-scan')));
        await tester.tap(find.byKey(const Key('fake-scan')));
        await tester.pump();
        expect(find.byKey(const Key('door-ready')), findsOneWidget);
        expect(find.text('Usuario Demo'), findsOneWidget);

        await tester.tap(find.byKey(const Key('door-confirm')));
        await tester.pump();
        expect(find.byKey(const Key('door-entered')), findsOneWidget);
        expect(find.textContaining('1 entrada registrada'), findsOneWidget);

        await tester.tap(find.byKey(const Key('door-next')));
        await tester.pump();
        expect(find.text('Listo para escanear'), findsOneWidget);
      });
    }

    testWidgets('a rejected ticket says why', (tester) async {
      final vm = DoorCheckViewModel(FakeDoorService()..checkInError = usedError)
        ..setAutoCheckIn(true);
      await pump(
        tester,
        MultiProvider(
          providers: [
            Provider<DoorScanner>.value(value: FakeScanner()),
            ChangeNotifierProvider.value(value: vm),
          ],
          child: const DoorCheckScreen(),
        ),
        const Size(1280, 900),
      );

      await tester.tap(find.byKey(const Key('fake-scan')));
      await tester.pump();

      expect(find.byKey(const Key('door-rejected')), findsOneWidget);
      expect(find.text('No puede entrar · Ya usado'), findsOneWidget);
    });

    for (final size in [const Size(390, 844), const Size(1280, 900)]) {
      testWidgets('Accesos shows attendance and the log ($size)', (tester) async {
        final vm = AccessLogViewModel(FakeDoorService(), clock: () => DateTime(2030, 1, 10, 20));
        await vm.load();
        await pump(
          tester,
          ChangeNotifierProvider.value(value: vm, child: const AdminAccessScreen()),
          size,
        );

        expect(find.text('Accesos'), findsOneWidget);
        expect(find.text('2/6'), findsOneWidget);
        expect(find.textContaining('2 de 6 asientos entraron'), findsOneWidget);
        expect(find.text('QR o código desconocido'), findsOneWidget);
      });
    }

    testWidgets('/plus: admins get «Validar entrada», users only their tickets', (tester) async {
      Future<void> open(SessionViewModel session) async {
        final wallet = await tester.runAsync(() async {
          final w = TicketWalletViewModel(FakeTicketService(), MemoryWalletStore(), session);
          await settle();
          return w;
        });
        await pump(
          tester,
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: session),
              ChangeNotifierProvider.value(value: wallet!),
              Provider<DoorScanner>.value(value: FakeScanner()),
              ChangeNotifierProvider(create: (_) => DoorCheckViewModel(FakeDoorService())),
            ],
            child: const PlusScreen(),
          ),
          const Size(1280, 900),
        );
      }

      final admin = await tester.runAsync(() async {
        final auth = FakeAuthService()
          ..stored = const AuthUser(id: 1, email: 'admin@mira.test', role: 'admin');
        final session = SessionViewModel(auth);
        await session.restore();
        return session;
      });
      await open(admin!);
      expect(find.text('Validar entrada'), findsWidgets);
      expect(find.byKey(const Key('door-code')), findsOneWidget);

      final user = await tester.runAsync(() async {
        final s = await signedIn();
        await settle();
        return s;
      });
      await open(user!);
      expect(find.text('Mis boletos digitales'), findsOneWidget);
      expect(find.byKey(const Key('door-code')), findsNothing);
    });
  });
}
