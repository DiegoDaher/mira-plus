import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/cinemas/models/cinema.dart';
import 'package:mira_plus/features/cinemas/services/cinema_service.dart';
import 'package:mira_plus/features/cinemas/view_models/cinemas_view_model.dart';

Map<String, dynamic> cinemaJson({
  int id = 1,
  String name = 'Mira+ Centro',
  String city = 'Durango',
  bool detail = false,
}) =>
    {
      'id': id,
      'name': name,
      'slug': 'mira-$id',
      'address': 'Av. Juárez 120, Centro',
      'city': city,
      'roomsCount': 2,
      'rooms': [
        {
          'id': 10 + id,
          'name': 'Sala 1',
          'format': '2D',
          if (detail) ...{'seatsCount': 96, 'vipSeats': 24, 'accessibleSeats': 2},
        },
        {
          'id': 20 + id,
          'name': 'Sala 2',
          'format': 'IMAX',
          if (detail) ...{'seatsCount': 112, 'vipSeats': 28, 'accessibleSeats': 2},
        },
      ],
    };

class FakeCinemaService implements CinemaService {
  List<Cinema> cinemas = [
    Cinema.fromJson(cinemaJson()),
    Cinema.fromJson(cinemaJson(id: 2, name: 'Mira+ Laguna', city: 'Torreón')),
  ];
  ApiException? failWith;

  @override
  Future<List<Cinema>> fetchCinemas({String? city}) async {
    if (failWith != null) throw failWith!;
    return cinemas;
  }

  @override
  Future<Cinema> fetchCinema(int id) async {
    if (failWith != null) throw failWith!;
    return Cinema.fromJson(cinemaJson(id: id, detail: true));
  }
}

void main() {
  group('Cinema', () {
    test('parses rooms, formats and capacity', () {
      final cinema = Cinema.fromJson(cinemaJson(detail: true));
      expect(cinema.roomTotal, 2);
      expect(cinema.formats, [RoomFormat.standard, RoomFormat.imax]);
      expect(cinema.seatTotal, 208);
      expect(cinema.rooms.last.vipSeats, 28);
    });

    test('an event cinema (without rooms) still parses', () {
      final cinema = Cinema.fromJson({'id': 2, 'name': 'Mira+ Paseo', 'slug': 'mira-paseo'});
      expect(cinema.rooms, isEmpty);
      expect(cinema.roomTotal, 0);
    });
  });

  group('CinemasViewModel', () {
    test('loads cinemas and filters by city', () async {
      final vm = CinemasViewModel(FakeCinemaService());
      await vm.load();
      expect(vm.status, ViewStatus.ready);
      expect(vm.cities, ['Durango', 'Torreón']);

      vm.setCity('Torreón');
      expect(vm.cinemas.single.name, 'Mira+ Laguna');
      vm.setCity(null);
      expect(vm.cinemas, hasLength(2));
    });

    test('empty and error states', () async {
      final service = FakeCinemaService()..cinemas = [];
      final vm = CinemasViewModel(service);
      await vm.load();
      expect(vm.status, ViewStatus.empty);

      service.failWith = const ApiException('Sin conexión');
      await vm.load();
      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, 'Sin conexión');
    });
  });

  group('CinemaDetailViewModel', () {
    test('loads the detail with room capacity', () async {
      final vm = CinemaDetailViewModel(FakeCinemaService(), 1);
      await vm.load();
      expect(vm.status, ViewStatus.ready);
      expect(vm.cinema!.rooms.first.seatsCount, 96);
    });

    test('a 404 shows a friendly message', () async {
      final service = FakeCinemaService()
        ..failWith = const ApiException('Recurso no encontrado', statusCode: 404);
      final vm = CinemaDetailViewModel(service, 99);
      await vm.load();
      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, contains('no existe'));
    });
  });
}
