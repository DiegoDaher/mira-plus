import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/movies/models/genre.dart';
import 'package:mira_plus/features/movies/models/movie.dart';
import 'package:mira_plus/features/movies/services/movie_service.dart';
import 'package:mira_plus/features/movies/view_models/catalog_view_model.dart';

import 'movie_model_test.dart' show movieJson;

class FakeMovieService implements MovieService {
  List<Movie> movies = [Movie.fromJson(movieJson)];
  ApiException? failWith;
  String? lastQuery;
  String? lastGenre;
  bool? lastUpcoming;

  @override
  Future<PagedResult<Movie>> fetchMovies({
    String? query,
    String? genreSlug,
    int? year,
    bool? upcoming,
    int page = 1,
  }) async {
    if (failWith != null) throw failWith!;
    lastQuery = query;
    lastGenre = genreSlug;
    lastUpcoming = upcoming;
    final items = query == null
        ? movies
        : movies.where((m) => m.title.toLowerCase().contains(query.toLowerCase())).toList();
    return PagedResult(items: items, total: items.length, currentPage: 1, lastPage: 1);
  }

  @override
  Future<List<Genre>> fetchGenres() async {
    if (failWith != null) throw failWith!;
    return const [Genre(id: 2, name: 'Animación', slug: 'animacion')];
  }

  @override
  Future<Movie> fetchMovie(int id) async => movies.first;
}

void main() {
  late FakeMovieService service;
  late CatalogViewModel vm;

  setUp(() {
    service = FakeMovieService();
    vm = CatalogViewModel(service, debounce: Duration.zero);
  });

  tearDown(() => vm.dispose());

  test('init loads genres, movies, years and featured movie', () async {
    await vm.init();

    expect(vm.status, ViewStatus.ready);
    expect(vm.featured?.title, 'Coco');
    expect(vm.genres, hasLength(1));
    expect(vm.years, [2017]);
    expect(vm.total, 1);
  });

  test('featured movie skips upcoming releases', () async {
    final upcoming = Movie.fromJson({...movieJson, 'id': 9, 'title': 'Pronto', 'isUpcoming': true});
    service.movies = [upcoming, ...service.movies];
    await vm.init();

    expect(vm.featured?.title, 'Coco');
  });

  test('init exposes the API error message', () async {
    service.failWith = const ApiException('Sin conexión');
    await vm.init();

    expect(vm.status, ViewStatus.error);
    expect(vm.errorMessage, 'Sin conexión');
    expect(vm.isBootstrapped, isFalse);
  });

  test('search with no results ends in empty state', () async {
    await vm.init();
    vm.onQueryChanged('  zzz ');
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(service.lastQuery, 'zzz');
    expect(vm.status, ViewStatus.empty);
    expect(vm.featured?.title, 'Coco', reason: 'hero keeps the unfiltered pick');
  });

  test('catalogue only asks for movies already in theatres', () async {
    await vm.init();
    expect(service.lastUpcoming, isFalse);
    await (vm..setGenre('animacion')).load();
    expect(service.lastUpcoming, isFalse);
  });

  test('genre filter is forwarded to the service', () async {
    await vm.init();
    await (vm..setGenre('animacion')).load();

    expect(service.lastGenre, 'animacion');
    expect(vm.hasFilters, isTrue);
  });
}
