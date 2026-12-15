import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/plus/models/digital_ticket.dart';
import 'package:mira_plus/features/plus/screens/digital_tickets_screen.dart';
import 'package:mira_plus/features/plus/screens/ticket_qr_screen.dart';
import 'package:mira_plus/features/plus/services/brightness_booster.dart';
import 'package:mira_plus/features/plus/services/ticket_service.dart';
import 'package:mira_plus/features/plus/services/ticket_wallet_store.dart';
import 'package:mira_plus/features/plus/view_models/ticket_qr_view_model.dart';
import 'package:mira_plus/features/plus/view_models/ticket_wallet_view_model.dart';
import 'package:mira_plus/features/reservations/screens/reservation_detail_screen.dart';
import 'package:mira_plus/features/reservations/view_models/reservations_view_model.dart';
import 'package:provider/provider.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;
import '../favorites/favorites_view_model_test.dart' show settle, signedIn;
import '../reservations/reservations_test.dart' show FakeReservationService, reservationJson;

/// The showtime of [reservationJson] starts 2030-01-10 01:00 UTC and lasts 105 min:
/// the door opens at 2029-01-09 23:00 UTC and closes at 2030-01-10 02:45 UTC.
final doorOpen = DateTime.utc(2030, 1, 10, 0, 30);

Map<String, dynamic> ticketJson({int id = 7, String? checkedInAt}) => {
  ...reservationJson(id: id),
  'checkedInAt': checkedInAt,
  'ticket': {
    'qrToken': 'MP1.$id.MP-7F3K2.${'s' * 43}',
    'validFrom': '2030-01-09T23:00:00.000+00:00',
    'validUntil': '2030-01-10T02:45:00.000+00:00',
  },
};

class FakeTicketService extends Fake implements TicketService {
  List<Map<String, dynamic>> wallet = [ticketJson()];
  ApiException? failWith;
  int walletCalls = 0;

  @override
  Future<List<DigitalTicket>> fetchWallet() async {
    walletCalls++;
    if (failWith != null) throw failWith!;
    return wallet.map(DigitalTicket.fromJson).toList();
  }

  @override
  Future<DigitalTicket> fetchTicket(int reservationId) async {
    if (failWith != null) throw failWith!;
    return DigitalTicket.fromJson(ticketJson(id: reservationId));
  }
}

class MemoryWalletStore implements TicketWalletStore {
  final Map<int, WalletSnapshot> saved = {};

  @override
  Future<WalletSnapshot?> load(int userId) async => saved[userId];

  @override
  Future<void> save(int userId, WalletSnapshot snapshot) async => saved[userId] = snapshot;

  @override
  Future<void> clear(int userId) async => saved.remove(userId);
}

class FakeBrightness implements BrightnessBooster {
  final calls = <String>[];

  @override
  Future<void> boost() async => calls.add('boost');

  @override
  Future<void> restore() async => calls.add('restore');
}

const offline = ApiException('No pudimos conectar con el servidor.');

void main() {
  group('DigitalTicket', () {
    final ticket = DigitalTicket.fromJson(ticketJson());

    test('reads the signed QR and its entry window', () {
      expect(ticket.qrToken, startsWith('MP1.7.MP-7F3K2.'));
      expect(ticket.validFrom.isAtSameMomentAs(DateTime.utc(2030, 1, 9, 23)), isTrue);
      expect(ticket.reservation.code, 'MP-7F3K2');
    });

    test('phase follows the window and the check-in', () {
      expect(ticket.phase(DateTime.utc(2030, 1, 9, 12)), TicketPhase.notYet);
      expect(ticket.phase(doorOpen), TicketPhase.open);
      expect(ticket.phase(DateTime.utc(2030, 1, 10, 3)), TicketPhase.expired);

      final used = DigitalTicket.fromJson(ticketJson(checkedInAt: '2030-01-10T00:40:00.000+00:00'));
      expect(used.phase(doorOpen), TicketPhase.used);
      expect(used.phaseLabel(doorOpen), startsWith('Entrada registrada a las'));
    });

    test('labels say when the door opens or closes', () {
      expect(ticket.phaseLabel(doorOpen), startsWith('Acceso abierto hasta las'));
      expect(ticket.phaseLabel(DateTime(2030, 1, 1)), contains('El acceso abre el'));
    });
  });

  group('TicketWalletViewModel', () {
    late FakeTicketService service;
    late MemoryWalletStore store;

    setUp(() {
      service = FakeTicketService();
      store = MemoryWalletStore();
    });

    TicketWalletViewModel wallet(SessionViewModel session) =>
        TicketWalletViewModel(service, store, session, clock: () => doorOpen);

    test('guests have no wallet and nothing is requested', () async {
      final session = SessionViewModel(FakeAuthService());
      await session.restore();
      final vm = wallet(session);
      await settle();

      expect(vm.status, ViewStatus.initial);
      expect(service.walletCalls, 0);
    });

    test('on login it syncs with the API and saves the tickets on the device', () async {
      final session = await signedIn();
      final vm = wallet(session);
      await settle();
      await settle();

      expect(vm.status, ViewStatus.ready);
      expect(vm.tickets.single.id, 7);
      expect(vm.offline, isFalse);
      expect(store.saved.values.single.tickets.single.qrToken, vm.tickets.single.qrToken);
    });

    test('without connection it shows the saved copy and says so', () async {
      final session = await signedIn();
      await settle();
      final userId = session.user!.id;
      store.saved[userId] = WalletSnapshot(
        tickets: [DigitalTicket.fromJson(ticketJson(id: 9))],
        savedAt: DateTime(2030, 1, 9, 20),
      );
      service.failWith = offline;

      final vm = wallet(session);
      await settle();
      await settle();

      expect(vm.status, ViewStatus.ready);
      expect(vm.offline, isTrue);
      expect(vm.byId(9), isNotNull);
      expect(vm.savedAt, DateTime(2030, 1, 9, 20));
    });

    test('without connection and nothing saved it is an error', () async {
      service.failWith = offline;
      final vm = wallet(await signedIn());
      await settle();
      await settle();

      expect(vm.status, ViewStatus.error);
    });

    test('saved tickets whose movie already ended are not shown', () async {
      final session = await signedIn();
      service.wallet = [ticketJson()];
      final vm = TicketWalletViewModel(
        service,
        store,
        session,
        clock: () => DateTime.utc(2030, 1, 11),
      );
      await settle();
      await settle();

      expect(vm.status, ViewStatus.empty);
    });

    test('logout erases the copy on the device', () async {
      final session = await signedIn();
      final vm = wallet(session);
      await settle();
      await settle();
      expect(store.saved, isNotEmpty);

      await session.logout();
      await settle();

      expect(store.saved, isEmpty);
      expect(vm.tickets, isEmpty);
    });
  });

  group('TicketQrViewModel', () {
    test('uses the fresh QR, or the saved one without connection', () async {
      final service = FakeTicketService();
      final session = await signedIn();
      final wallet = TicketWalletViewModel(
        service,
        MemoryWalletStore(),
        session,
        clock: () => doorOpen,
      );
      await settle();
      await settle();

      final online = TicketQrViewModel(service, wallet, 7);
      await online.load();
      expect(online.offline, isFalse);
      expect(online.ticket!.id, 7);

      service.failWith = offline;
      final cached = TicketQrViewModel(service, wallet, 7);
      await cached.load();
      expect(cached.status, ViewStatus.ready);
      expect(cached.offline, isTrue);

      final unknown = TicketQrViewModel(service, wallet, 99);
      await unknown.load();
      expect(unknown.status, ViewStatus.error);
    });

    test('a ticket of another account is a clear error', () async {
      final service = FakeTicketService()
        ..failWith = const ApiException('Este boleto no es tuyo', statusCode: 403);
      final session = SessionViewModel(FakeAuthService());
      final wallet = TicketWalletViewModel(service, MemoryWalletStore(), session);
      final vm = TicketQrViewModel(service, wallet, 7);
      await vm.load();

      expect(vm.errorMessage, 'Este boleto pertenece a otra cuenta.');
    });
  });

  group('screens', () {
    Future<(TicketWalletViewModel, FakeTicketService)> openWallet(
      WidgetTester tester, {
      bool offlineCopy = false,
    }) async {
      final service = FakeTicketService();
      final store = MemoryWalletStore();
      final wallet = await tester.runAsync(() async {
        final session = await signedIn();
        await settle();
        if (offlineCopy) {
          store.saved[session.user!.id] = WalletSnapshot(
            tickets: [DigitalTicket.fromJson(ticketJson())],
            savedAt: DateTime(2030, 1, 9, 20),
          );
          service.failWith = offline;
        }
        final vm = TicketWalletViewModel(service, store, session, clock: () => doorOpen);
        await settle();
        await settle();
        return vm;
      });
      return (wallet!, service);
    }

    Future<void> pump(WidgetTester tester, Widget child, {Size size = const Size(390, 844)}) async {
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

    testWidgets('Mis boletos digitales lists the tickets with where they stand', (tester) async {
      final (wallet, _) = await openWallet(tester);
      await pump(
        tester,
        ChangeNotifierProvider.value(value: wallet, child: const DigitalTicketsScreen()),
      );

      expect(find.text('Mis boletos digitales'), findsOneWidget);
      expect(find.byKey(const Key('wallet-ticket-7')), findsOneWidget);
      expect(find.textContaining('Acceso abierto hasta las'), findsOneWidget);
      expect(find.byKey(const Key('offline-banner')), findsNothing);
    });

    testWidgets('offline, the saved tickets show with a warning', (tester) async {
      final (wallet, _) = await openWallet(tester, offlineCopy: true);
      await pump(
        tester,
        ChangeNotifierProvider.value(value: wallet, child: const DigitalTicketsScreen()),
      );
      await tester.runAsync(settle);
      await tester.pump();

      expect(find.byKey(const Key('offline-banner')), findsOneWidget);
      expect(find.byKey(const Key('wallet-ticket-7')), findsOneWidget);
    });

    for (final size in [const Size(390, 844), const Size(1280, 900)]) {
      testWidgets('the QR screen shows the code, turns the brightness up and back ($size)', (
        tester,
      ) async {
        final (wallet, service) = await openWallet(tester);
        final vm = TicketQrViewModel(service, wallet, 7);
        await tester.runAsync(vm.load);
        final brightness = FakeBrightness();

        await pump(
          tester,
          MultiProvider(
            providers: [
              Provider<BrightnessBooster>.value(value: brightness),
              ChangeNotifierProvider.value(value: vm),
            ],
            child: const TicketQrScreen(),
          ),
          size: size,
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();

        expect(find.byKey(const Key('ticket-qr')), findsOneWidget);
        expect(find.text('MP-7F3K2'), findsOneWidget);
        expect(brightness.calls, ['boost']);

        await tester.pumpWidget(const SizedBox());
        expect(brightness.calls, ['boost', 'restore']);
      });
    }

    testWidgets('the ticket of an upcoming reservation offers «Mostrar QR»', (tester) async {
      final vm = ReservationDetailViewModel(FakeReservationService(), 7);
      await vm.load();
      await pump(
        tester,
        ChangeNotifierProvider.value(value: vm, child: const ReservationDetailScreen()),
      );

      expect(find.byKey(const Key('show-qr')), findsOneWidget);
    });
  });
}
