import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/utils/date_format.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/movies/models/movie.dart';
import 'package:mira_plus/features/movies/view_models/upcoming_view_model.dart';
import 'package:mira_plus/features/movies/widgets/release_countdown.dart';

import 'catalog_view_model_test.dart' show FakeMovieService;
import 'movie_model_test.dart' show movieJson;

Movie _upcoming(int id, String date) =>
    Movie.fromJson({...movieJson, 'id': id, 'releaseDate': date, 'isUpcoming': true});

void main() {
  group('CountdownParts', () {
    test('splits a duration into days, hours, minutes and seconds', () {
      final p = CountdownParts.of(const Duration(days: 3, hours: 4, minutes: 5, seconds: 6));
      expect([p.days, p.hours, p.minutes, p.seconds], [3, 4, 5, 6]);
      expect(p.isOver, isFalse);
    });

    test('a past date counts as zero', () {
      final p = CountdownParts.of(const Duration(seconds: -30));
      expect(p.isOver, isTrue);
    });

    test('pads to two digits', () => expect(CountdownParts.pad(7), '07'));
  });

  test('DateFormatEs formats in Spanish', () {
    expect(DateFormatEs.long(DateTime(2027, 1, 15)), '15 de enero de 2027');
    expect(DateFormatEs.short(DateTime(2027, 9, 3)), '3 SEP');
  });

  group('ReleaseCountdown widget', () {
    Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('shows the remaining time and ticks every second', (tester) async {
      var now = DateTime(2027, 1, 1, 10);
      await tester.pumpWidget(wrap(ReleaseCountdown(
        target: DateTime(2027, 1, 3, 12, 30),
        clock: () => now,
      )));
      expect(find.text('2'), findsOneWidget); // days
      expect(find.text('02'), findsOneWidget); // hours
      expect(find.text('30'), findsOneWidget); // minutes
      expect(find.text('00'), findsOneWidget); // seconds

      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('59'), findsOneWidget);
      expect(find.text('29'), findsOneWidget);

      await tester.pumpWidget(const SizedBox()); // disposes the timer
    });

    testWidgets('says it is out once the date has passed', (tester) async {
      await tester.pumpWidget(wrap(ReleaseCountdown(
        target: DateTime(2020),
        clock: () => DateTime(2027),
      )));
      expect(find.text('¡Ya en cines!'), findsOneWidget);
    });
  });

  group('UpcomingViewModel', () {
    late FakeMovieService service;
    late UpcomingViewModel vm;

    setUp(() {
      service = FakeMovieService();
      vm = UpcomingViewModel(service);
    });

    tearDown(() => vm.dispose());

    test('asks the API for upcoming releases and splits next / later', () async {
      service.movies = [_upcoming(1, '2030-01-01'), _upcoming(2, '2030-02-01')];
      await vm.load();

      expect(service.lastUpcoming, isTrue);
      expect(vm.status, ViewStatus.ready);
      expect(vm.next?.id, 1);
      expect(vm.later.map((m) => m.id), [2]);
    });

    test('no releases ends in the empty state', () async {
      service.movies = [];
      await vm.load();
      expect(vm.status, ViewStatus.empty);
      expect(vm.next, isNull);
    });

    test('API errors are exposed', () async {
      service.failWith = const ApiException('Sin conexión');
      await vm.load();
      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, 'Sin conexión');
    });
  });
}
