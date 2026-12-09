import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/reservations/models/reservation.dart';
import 'package:mira_plus/features/reservations/services/reservation_service.dart';
import 'package:mira_plus/features/reservations/view_models/reservations_view_model.dart';
import 'package:mira_plus/features/reservations/view_models/seat_selection_view_model.dart';

import '../showtimes/showtimes_test.dart' show showtimeJson;

/// Room of 3 rows (A–C) × 6 seats: row C is VIP, A1 and A6 are accessible.
/// [taken] lists labels already booked.
Map<String, dynamic> seatMapJson({Set<String> taken = const {'B3'}}) {
  final seats = <Map<String, dynamic>>[];
  var id = 1;
  for (final row in ['A', 'B', 'C']) {
    for (var n = 1; n <= 6; n++) {
      final type = row == 'C'
          ? 'vip'
          : (row == 'A' && (n == 1 || n == 6))
              ? 'accessible'
              : 'standard';
      seats.add({
        'id': id++,
        'row': row,
        'number': n,
        'label': '$row$n',
        'type': type,
        'price': type == 'vip' ? 135 : 95,
        'status': taken.contains('$row$n') ? 'taken' : 'available',
      });
    }
  }
  return {
    'showtime': showtimeJson(),
    'rows': ['A', 'B', 'C'],
    'columns': 6,
    'prices': {'standard': 95, 'vip': 135, 'accessible': 95},
    'seats': seats,
  };
}

Map<String, dynamic> reservationJson({
  int id = 7,
  String status = 'confirmed',
  List<String> seats = const ['B1', 'C2'],
  String startsAt = '2030-01-10T01:00:00.000+00:00',
}) =>
    {
      'id': id,
      'code': 'MP-7F3K2',
      'status': status,
      'total': 230,
      'seats': seats,
      'showtimeId': 1,
      'createdAt': '2029-12-20T18:00:00.000+00:00',
      'cancelledAt': status == 'cancelled' ? '2029-12-21T18:00:00.000+00:00' : null,
      'showtime': showtimeJson(startsAt: startsAt),
    };

class FakeReservationService implements ReservationService {
  Set<String> taken = {'B3'};

  /// Labels someone else books between loading the map and confirming.
  Set<String> stolen = {};
  ApiException? failWith;
  List<int>? lastSeatIds;
  List<Reservation> mine = [Reservation.fromJson(reservationJson())];
  final cancelled = <int>[];

  @override
  Future<SeatMap> fetchSeatMap(int showtimeId) async {
    if (failWith != null) throw failWith!;
    return SeatMap.fromJson(seatMapJson(taken: taken));
  }

  @override
  Future<Reservation> createReservation(int showtimeId, List<int> seatIds) async {
    lastSeatIds = seatIds;
    if (stolen.isNotEmpty) {
      taken = {...taken, ...stolen};
      throw ApiException(
        'El asiento ${stolen.join(', ')} ya fue reservado; elige otro lugar',
        statusCode: 409,
      );
    }
    if (failWith != null) throw failWith!;
    return Reservation.fromJson(reservationJson());
  }

  @override
  Future<List<Reservation>> fetchMine(ReservationScope scope) async {
    if (failWith != null) throw failWith!;
    return scope == ReservationScope.upcoming ? mine : const [];
  }

  @override
  Future<Reservation> fetchReservation(int id) async {
    if (failWith != null) throw failWith!;
    return Reservation.fromJson(reservationJson(id: id));
  }

  @override
  Future<Reservation> cancel(int id) async {
    if (failWith != null) throw failWith!;
    cancelled.add(id);
    return Reservation.fromJson(reservationJson(id: id, status: 'cancelled'));
  }
}

void main() {
  group('models', () {
    test('seat map: layout, types, prices and availability', () {
      final map = SeatMap.fromJson(seatMapJson());
      expect(map.rows, ['A', 'B', 'C']);
      expect(map.seatAt('A', 1)!.type, SeatType.accessible);
      expect(map.seatAt('C', 4)!.type, SeatType.vip);
      expect(map.seatAt('B', 3)!.taken, isTrue);
      expect(map.prices[SeatType.vip], 135);
      expect(map.availableCount, 17);
      expect(map.showtime.movie.title, 'Coco');
    });

    test('reservation: seats, total and status', () {
      final r = Reservation.fromJson(reservationJson());
      expect(r.code, 'MP-7F3K2');
      expect(r.ticketsLabel, '2 boletos');
      expect(r.totalLabel, '\$230');
      expect(r.isUpcoming(DateTime(2029)), isTrue);
      expect(r.isUpcoming(DateTime(2031)), isFalse);

      final cancelled = Reservation.fromJson(reservationJson(status: 'cancelled'));
      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.isUpcoming(DateTime(2029)), isFalse);
      expect(cancelled.seats, ['B1', 'C2'], reason: 'the snapshot survives the cancellation');
    });
  });

  group('SeatSelectionViewModel', () {
    test('selects in seat order, ignores taken seats and sums prices', () async {
      final vm = SeatSelectionViewModel(FakeReservationService(), 1);
      await vm.load();
      final map = vm.map!;

      vm.toggle(map.seatAt('C', 2)!);
      vm.toggle(map.seatAt('B', 1)!);
      vm.toggle(map.seatAt('B', 3)!); // taken
      expect(vm.selected.map((s) => s.label), ['B1', 'C2']);
      expect(vm.total, 230);
      expect(vm.totalLabel, '\$230');

      vm.toggle(map.seatAt('B', 1)!);
      expect(vm.selected.map((s) => s.label), ['C2']);
    });

    test('allows at most 8 seats', () async {
      final vm = SeatSelectionViewModel(FakeReservationService(), 1);
      await vm.load();
      for (var n = 1; n <= 6; n++) {
        vm.toggle(vm.map!.seatAt('A', n)!);
      }
      vm.toggle(vm.map!.seatAt('C', 1)!);
      vm.toggle(vm.map!.seatAt('C', 2)!);
      vm.toggle(vm.map!.seatAt('C', 3)!);
      expect(vm.selected, hasLength(SeatSelectionViewModel.maxSeats));
      expect(vm.notice, contains('hasta 8'));
    });

    test('confirms and returns the reservation', () async {
      final service = FakeReservationService();
      final vm = SeatSelectionViewModel(service, 1);
      await vm.load();
      expect(vm.canConfirm, isFalse);
      vm.toggle(vm.map!.seatAt('B', 1)!);

      final reservation = await vm.confirm();
      expect(reservation!.code, 'MP-7F3K2');
      expect(service.lastSeatIds, [vm.map!.seatAt('B', 1)!.id]);
      expect(vm.submitting, isFalse);
    });

    test('a 409 reloads the map and drops only the seats that were taken', () async {
      final service = FakeReservationService();
      final vm = SeatSelectionViewModel(service, 1);
      await vm.load();
      vm.toggle(vm.map!.seatAt('B', 1)!);
      vm.toggle(vm.map!.seatAt('B', 2)!);
      service.stolen = {'B2'};

      final reservation = await vm.confirm();
      expect(reservation, isNull);
      expect(vm.noticeIsConflict, isTrue);
      expect(vm.notice, contains('B2'));
      expect(vm.map!.seatAt('B', 2)!.taken, isTrue);
      expect(vm.selected.map((s) => s.label), ['B1']);
    });

    test('a 404 shows a friendly error', () async {
      final service = FakeReservationService()
        ..failWith = const ApiException('Recurso no encontrado', statusCode: 404);
      final vm = SeatSelectionViewModel(service, 99);
      await vm.load();
      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, contains('no existe'));
    });
  });

  group('MyReservationsViewModel', () {
    test('loads by scope and cancels without reloading', () async {
      final service = FakeReservationService();
      final vm = MyReservationsViewModel(service);
      await vm.load();
      expect(vm.status, ViewStatus.ready);

      final error = await vm.cancel(vm.reservations.single);
      expect(error, isNull);
      expect(service.cancelled, [7]);
      expect(vm.status, ViewStatus.empty);

      await vm.setScope(ReservationScope.past);
      expect(vm.status, ViewStatus.empty);
    });

    test('a failed cancellation keeps the ticket and returns the message', () async {
      final service = FakeReservationService();
      final vm = MyReservationsViewModel(service);
      await vm.load();
      service.failWith = const ApiException('Esta reserva ya estaba cancelada', statusCode: 409);
      final error = await vm.cancel(vm.reservations.single);
      expect(error, 'Esta reserva ya estaba cancelada');
      expect(vm.reservations, hasLength(1));
      expect(vm.cancellingId, isNull);
    });
  });

  group('ReservationDetailViewModel', () {
    test('loads, cancels and explains a 403', () async {
      final service = FakeReservationService();
      final vm = ReservationDetailViewModel(service, 7);
      await vm.load();
      expect(vm.reservation!.isCancelled, isFalse);
      expect(await vm.cancel(), isNull);
      expect(vm.reservation!.isCancelled, isTrue);

      service.failWith = const ApiException('Esta reserva no es tuya', statusCode: 403);
      final other = ReservationDetailViewModel(service, 8);
      await other.load();
      expect(other.errorMessage, contains('otra cuenta'));
    });
  });
}
