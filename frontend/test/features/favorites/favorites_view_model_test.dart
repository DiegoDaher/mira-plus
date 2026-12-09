import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/favorites/services/favorite_service.dart';
import 'package:mira_plus/features/favorites/view_models/favorites_view_model.dart';
import 'package:mira_plus/features/movies/models/movie.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;
import '../movies/movie_model_test.dart' show movieJson;

final coco = Movie.fromJson(movieJson);
final soul = Movie.fromJson({...movieJson, 'id': 3, 'title': 'Soul'});

class FakeFavoriteService implements FavoriteService {
  List<Movie> stored = [coco];
  ApiException? failWith;
  int fetches = 0;
  final List<String> calls = [];

  @override
  Future<List<Movie>> fetchFavorites() async {
    fetches++;
    if (failWith != null) throw failWith!;
    return List.of(stored);
  }

  @override
  Future<void> add(int movieId) async {
    calls.add('add $movieId');
    if (failWith != null) throw failWith!;
  }

  @override
  Future<void> remove(int movieId) async {
    calls.add('remove $movieId');
    if (failWith != null) throw failWith!;
  }
}

/// A logged-in session (restore() finds a stored user).
Future<SessionViewModel> signedIn() async {
  final auth = FakeAuthService();
  await auth.login(email: 'ana@mira.test', password: 'x');
  return SessionViewModel(auth)..restore();
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeFavoriteService service;

  setUp(() => service = FakeFavoriteService());

  test('guests have no favorites and nothing is requested', () async {
    final session = SessionViewModel(FakeAuthService());
    await session.restore();
    final vm = FavoritesViewModel(service, session);

    expect(vm.isSignedIn, isFalse);
    expect(vm.isFavorite(coco.id), isFalse);
    expect(await vm.toggle(coco), isNotNull);
    expect(service.fetches, 0);
    expect(service.calls, isEmpty);
  });

  test('loads when the session logs in and clears on logout', () async {
    final session = await signedIn();
    final vm = FavoritesViewModel(service, session);
    await settle();

    expect(vm.status, ViewStatus.ready);
    expect(vm.isFavorite(coco.id), isTrue);

    await session.logout();
    expect(vm.status, ViewStatus.initial);
    expect(vm.movies, isEmpty);
    expect(vm.isFavorite(coco.id), isFalse);
  });

  test('toggle adds at the front and removes, optimistically', () async {
    final vm = FavoritesViewModel(service, await signedIn());
    await settle();

    final adding = vm.toggle(soul);
    expect(vm.isFavorite(soul.id), isTrue, reason: 'heart changes before the API answers');
    expect(await adding, isNull);
    expect(vm.movies.map((m) => m.title), ['Soul', 'Coco']);

    expect(await vm.toggle(coco), isNull);
    expect(vm.movies.map((m) => m.title), ['Soul']);
    expect(service.calls, ['add 3', 'remove ${coco.id}']);
  });

  test('a failed toggle rolls back and returns the message', () async {
    final vm = FavoritesViewModel(service, await signedIn());
    await settle();
    service.failWith = const ApiException('Sin conexión');

    expect(await vm.toggle(soul), 'Sin conexión');
    expect(vm.isFavorite(soul.id), isFalse);
    expect(vm.movies.map((m) => m.title), ['Coco']);
    expect(vm.status, ViewStatus.ready);
  });

  test('409 on add and 404 on remove count as success', () async {
    final vm = FavoritesViewModel(service, await signedIn());
    await settle();

    service.failWith = const ApiException('Ya existe', statusCode: 409);
    expect(await vm.toggle(soul), isNull);
    expect(vm.isFavorite(soul.id), isTrue);

    service.failWith = const ApiException('No existe', statusCode: 404);
    expect(await vm.toggle(coco), isNull);
    expect(vm.isFavorite(coco.id), isFalse);
  });

  test('removing the last favorite ends in the empty state', () async {
    final vm = FavoritesViewModel(service, await signedIn());
    await settle();

    await vm.toggle(coco);
    expect(vm.status, ViewStatus.empty);
  });

  test('load error is exposed for the retry button', () async {
    service.failWith = const ApiException('Sin conexión');
    final vm = FavoritesViewModel(service, await signedIn());
    await settle();

    expect(vm.status, ViewStatus.error);
    expect(vm.errorMessage, 'Sin conexión');
  });
}
