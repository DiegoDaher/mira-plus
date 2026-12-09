import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/utils/date_format.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/cinemas/models/cinema.dart';
import 'package:mira_plus/features/showtimes/models/showtime.dart';
import 'package:mira_plus/features/showtimes/services/showtime_service.dart';
import 'package:mira_plus/features/showtimes/view_models/showtimes_view_model.dart';

Map<String, dynamic> showtimeJson({
  int id = 1,
  int movieId = 2,
  String title = 'Coco',
  int cinemaId = 1,
  String cinemaName = 'Mira+ Centro',
  String startsAt = '2030-01-10T01:00:00.000+00:00',
  num price = 95,
  String format = '3D',
  int? seatsAvailable = 80,
}) =>
    {
      'id': id,
      'movieId': movieId,
      'roomId': 2,
      'startsAt': startsAt,
      'endsAt': '2030-01-10T02:45:00.000+00:00',
      'price': price,
      'language': 'sub',
      'movie': {
        'id': movieId,
        'title': title,
        'slug': 'coco',
        'posterUrl': null,
        'classification': 'A',
        'durationMin': 105,
      },
      'room': {
        'id': 2,
        'name': 'Sala 2',
        'format': format,
        'cinema': {
          'id': cinemaId,
          'name': cinemaName,
          'slug': 'mira-$cinemaId',
          'address': 'Av. Juárez 120, Centro',
          'city': 'Durango',
        },
      },
      'seatsTotal': 80,
      'seatsAvailable': seatsAvailable,
    };

class FakeShowtimeService implements ShowtimeService {
  List<Showtime> showtimes = [
    Showtime.fromJson(showtimeJson()),
    Showtime.fromJson(showtimeJson(id: 2, startsAt: '2030-01-10T03:00:00.000+00:00')),
    Showtime.fromJson(
      showtimeJson(id: 3, cinemaId: 2, cinemaName: 'Mira+ Paseo', seatsAvailable: 6),
    ),
  ];
  ApiException? failWith;
  DateTime? lastDate;

  @override
  Future<List<Showtime>> fetchShowtimes({int? movieId, int? cinemaId, DateTime? date}) async {
    if (failWith != null) throw failWith!;
    lastDate = date;
    return showtimes;
  }

  @override
  Future<Showtime> fetchShowtime(int id) async {
    if (failWith != null) throw failWith!;
    return showtimes.firstWhere((s) => s.id == id, orElse: () => showtimes.first);
  }
}

void main() {
  group('Showtime', () {
    test('parses movie, room, cinema, price and seats', () {
      final s = Showtime.fromJson(showtimeJson(seatsAvailable: 6));
      expect(s.startsAt.isUtc, isFalse);
      expect(s.room.format, RoomFormat.threeD);
      expect(s.cinema.name, 'Mira+ Centro');
      expect(s.language, ShowtimeLanguage.sub);
      expect(s.priceLabel, '\$95');
      expect(s.almostFull, isTrue);
      expect(s.soldOut, isFalse);
      expect(Showtime.fromJson(showtimeJson(seatsAvailable: 0)).soldOut, isTrue);
      expect(formatMxn(75.5), '\$75.50');
    });

    test('date helpers for the strip and the API', () {
      final d = DateTime(2026, 12, 12); // a Saturday
      expect(DateFormatEs.weekdayShort(d), 'SÁB');
      expect(DateFormatEs.isoDay(DateTime(2027, 1, 5)), '2027-01-05');
    });
  });

  group('ShowtimesViewModel', () {
    DateTime clock() => DateTime(2026, 12, 8, 22, 30);

    test('offers a week starting today and asks for the selected day', () async {
      final service = FakeShowtimeService();
      final vm = ShowtimesViewModel(service, movieId: 2, clock: clock);
      expect(vm.days, hasLength(7));
      expect(vm.days.first, DateTime(2026, 12, 8));
      expect(vm.days.last, DateTime(2026, 12, 14));

      await vm.load();
      expect(vm.status, ViewStatus.ready);
      expect(service.lastDate, DateTime(2026, 12, 8));

      await vm.nextDay();
      expect(service.lastDate, DateTime(2026, 12, 9));
    });

    test('groups by cinema for a movie and by movie for a cinema', () async {
      final byMovie = ShowtimesViewModel(FakeShowtimeService(), movieId: 2, clock: clock);
      await byMovie.load();
      expect(byMovie.groups.map((g) => g.first.cinema.name), ['Mira+ Centro', 'Mira+ Paseo']);
      expect(byMovie.groups.first.showtimes, hasLength(2));

      final byCinema = ShowtimesViewModel(FakeShowtimeService(), cinemaId: 1, clock: clock);
      await byCinema.load();
      expect(byCinema.groups.single.showtimes, hasLength(3));
    });

    test('empty and error states', () async {
      final service = FakeShowtimeService()..showtimes = [];
      final vm = ShowtimesViewModel(service, movieId: 2, clock: clock);
      await vm.load();
      expect(vm.status, ViewStatus.empty);
      expect(vm.isLastDay, isFalse);

      service.failWith = const ApiException('Sin conexión');
      await vm.selectDate(vm.days.last);
      expect(vm.status, ViewStatus.error);
      expect(vm.isLastDay, isTrue);
    });
  });
}
