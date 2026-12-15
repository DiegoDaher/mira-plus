import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/movies/models/genre.dart';
import 'package:mira_plus/features/movies/models/movie.dart';
import 'package:mira_plus/features/movies/models/movie_sort.dart';
import 'package:mira_plus/features/movies/services/movie_service.dart';
import 'package:mira_plus/features/movies/view_models/catalog_view_model.dart';

import 'movie_model_test.dart' show movieJson;

class FakeMovieService implements MovieService {
  List<Movie> movies = [Movie.fromJson(movieJson)];
  ApiException? failWith;
  String? lastQuery;
  String? lastGenre;
  bool? lastUpcoming;
  MovieSort? lastSort;

  /// `/movies` or `/movies/search`, the endpoint the last request used.
  String? lastEndpoint;

  @override
  Future<PagedResult<Movie>> fetchMovies({
    String? query,
    String? genreSlug,
    int? year,
    bool? upcoming,
    MovieSort? sort,
    int page = 1,
  }) async {
    lastEndpoint = '/movies';
    return _filter(query: query, genreSlug: genreSlug, upcoming: upcoming, sort: sort);
  }

  @override
  Future<PagedResult<Movie>> searchMovies({
    required String query,
    String? genreSlug,
    int? year,
    bool? upcoming,
    MovieSort? sort,
    int page = 1,
  }) async {
    lastEndpoint = '/movies/search';
    return _filter(query: query, genreSlug: genreSlug, upcoming: upcoming, sort: sort);
  }

  Future<PagedResult<Movie>> _filter({
    String? query,
    String? genreSlug,
    bool? upcoming,
    MovieSort? sort,
  }) async {
    if (failWith != null) throw failWith!;
    lastQuery = query;
    lastGenre = genreSlug;
    lastUpcoming = upcoming;
    lastSort = sort;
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

  test('with text the grid uses /movies/search; without text, /movies', () async {
    await vm.init();
    expect(service.lastEndpoint, '/movies');

    vm.onQueryChanged('co');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(service.lastEndpoint, '/movies/search');
    expect(service.lastQuery, 'co');
    expect(vm.isSearching, isTrue);
    expect(vm.status, ViewStatus.ready);

    vm.onQueryChanged('   ');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(service.lastEndpoint, '/movies');
    expect(service.lastQuery, isNull);
  });

  test('sort is forwarded to the service', () async {
    await vm.init();
    vm.setSort(MovieSort.rating);
    await Future<void>.delayed(Duration.zero);

    expect(service.lastSort, MovieSort.rating);
    expect(vm.hasFilters, isFalse, reason: 'sorting is not a filter');
  });

  test('clearFilters resets text, genre, year and sort', () async {
    await vm.init();
    vm
      ..onQueryChanged('zzz')
      ..setGenre('animacion')
      ..setYear(2017)
      ..setSort(MovieSort.release);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(vm.status, ViewStatus.empty);
    final version = vm.filtersVersion;

    await vm.clearFilters();

    expect(vm.hasFilters, isFalse);
    expect(vm.sort, isNull);
    expect(vm.filtersVersion, version + 1);
    expect(service.lastEndpoint, '/movies');
    expect(vm.status, ViewStatus.ready);
  });
}
