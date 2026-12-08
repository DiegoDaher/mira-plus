import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/utils/date_format.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/events/models/cinema_event.dart';
import 'package:mira_plus/features/events/services/event_service.dart';
import 'package:mira_plus/features/events/view_models/events_view_model.dart';

import '../movies/movie_model_test.dart' show movieJson;

Map<String, dynamic> eventJson({
  int id = 1,
  String type = 'marathon',
  String startsAt = '2030-01-10T20:00:00.000+00:00',
  String? endsAt = '2030-01-11T05:30:00.000+00:00',
  num? price = 320,
}) =>
    {
      'id': id,
      'title': 'Maratón Nolan',
      'slug': 'maraton-nolan',
      'type': type,
      'description': 'Tres películas seguidas.',
      'posterUrl': null,
      'startsAt': startsAt,
      'endsAt': endsAt,
      'price': price,
      'capacity': 180,
      'cinema': {'id': 2, 'name': 'Mira+ Paseo', 'slug': 'mira-paseo', 'city': 'Durango'},
      'moviesCount': 3,
    };

class FakeEventService implements EventService {
  List<CinemaEvent> events = [CinemaEvent.fromJson(eventJson())];
  ApiException? failWith;
  EventType? lastType;

  @override
  Future<PagedResult<CinemaEvent>> fetchEvents({EventType? type, int page = 1}) async {
    if (failWith != null) throw failWith!;
    lastType = type;
    final items = type == null ? events : events.where((e) => e.type == type).toList();
    return PagedResult(items: items, total: items.length, currentPage: 1, lastPage: 1);
  }

  @override
  Future<CinemaEvent> fetchEvent(int id) async {
    if (failWith != null) throw failWith!;
    return CinemaEvent.fromJson({
      ...eventJson(id: id),
      'movies': [movieJson, {...movieJson, 'id': 3, 'title': 'Soul'}],
    });
  }
}

void main() {
  group('CinemaEvent', () {
    test('parses type, cinema, price and converts dates to local time', () {
      final event = CinemaEvent.fromJson(eventJson());
      expect(event.type, EventType.marathon);
      expect(event.cinema?.name, 'Mira+ Paseo');
      expect(event.priceLabel, r'$320 MXN');
      expect(event.movieTotal, 3);
      expect(event.startsAt.isUtc, isFalse);
      expect(event.startsAt, DateTime.utc(2030, 1, 10, 20).toLocal());
    });

    test('maps every API type and labels free events', () {
      expect(EventType.fromApi('special_screening'), EventType.specialScreening);
      expect(EventType.fromApi('festival').label, 'Festival');
      final free = CinemaEvent.fromJson(eventJson(price: null));
      expect(free.priceLabel, 'Entrada libre');
      expect(CinemaEvent.fromJson(eventJson(price: 90.5)).priceLabel, r'$90.50 MXN');
    });

    test('isHappening is true only between start and end', () {
      final event = CinemaEvent.fromJson(eventJson());
      final start = event.startsAt;
      expect(event.isHappening(start.subtract(const Duration(minutes: 1))), isFalse);
      expect(event.isHappening(start.add(const Duration(hours: 1))), isTrue);
      expect(event.isHappening(event.endsAt!.add(const Duration(minutes: 1))), isFalse);
    });
  });

  group('DateFormatEs.range', () {
    test('one night, even when it ends after midnight', () {
      expect(
        DateFormatEs.range(DateTime(2030, 1, 10, 20), DateTime(2030, 1, 11, 1, 30)),
        'jueves 10 de enero · 20:00 – 01:30',
      );
    });

    test('several days', () {
      expect(
        DateFormatEs.range(DateTime(2030, 1, 10, 11), DateTime(2030, 1, 13, 21)),
        '10 de enero – 13 de enero de 2030',
      );
    });

    test('no end time', () {
      expect(DateFormatEs.range(DateTime(2030, 1, 10, 19, 30), null), 'jueves 10 de enero · 19:30');
    });
  });

  group('EventsViewModel', () {
    late FakeEventService service;
    late EventsViewModel vm;

    setUp(() {
      service = FakeEventService();
      vm = EventsViewModel(service);
    });

    tearDown(() => vm.dispose());

    test('loads events', () async {
      await vm.load();
      expect(vm.status, ViewStatus.ready);
      expect(vm.events, hasLength(1));
    });

    test('type filter is forwarded and can end empty', () async {
      await vm.setType(EventType.festival);
      expect(service.lastType, EventType.festival);
      expect(vm.status, ViewStatus.empty);

      await vm.setType(null);
      expect(service.lastType, isNull);
      expect(vm.status, ViewStatus.ready);
    });

    test('errors are exposed', () async {
      service.failWith = const ApiException('Sin conexión');
      await vm.load();
      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, 'Sin conexión');
    });
  });

  group('EventDetailViewModel', () {
    test('loads the program in order', () async {
      final vm = EventDetailViewModel(FakeEventService(), 7);
      await vm.load();
      expect(vm.status, ViewStatus.ready);
      expect(vm.event?.movies.map((m) => m.title), ['Coco', 'Soul']);
      vm.dispose();
    });

    test('404 shows a friendly message', () async {
      final vm = EventDetailViewModel(
        FakeEventService()..failWith = const ApiException('x', statusCode: 404),
        7,
      );
      await vm.load();
      expect(vm.errorMessage, 'Este evento no existe o ya fue retirado.');
      vm.dispose();
    });
  });
}
