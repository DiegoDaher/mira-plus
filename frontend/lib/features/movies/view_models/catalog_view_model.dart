import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/paged_result.dart';
import '../../../core/utils/view_status.dart';
import '../models/genre.dart';
import '../models/movie.dart';
import '../models/movie_sort.dart';
import '../services/movie_service.dart';

class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel(this._service, {this.debounce = const Duration(milliseconds: 350)});

  final MovieService _service;
  final Duration debounce;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;

  /// Featured movie for the hero banner (first of the unfiltered catalogue).
  Movie? featured;
  List<Movie> movies = const [];
  List<Genre> genres = const [];
  List<int> years = const [];
  int total = 0;

  String query = '';
  String? genreSlug;
  int? year;

  /// `null` = orden por defecto (relevancia al buscar, más recientes sin texto).
  MovieSort? sort;

  /// Cambia cada vez que se limpian los filtros; la pantalla lo usa como `key`
  /// para reconstruir el buscador y los dropdowns con sus valores iniciales.
  int filtersVersion = 0;

  bool get hasFilters => query.isNotEmpty || genreSlug != null || year != null;
  bool get isSearching => query.isNotEmpty;
  bool get isBootstrapped => featured != null || genres.isNotEmpty;

  Timer? _debounceTimer;
  int _requestId = 0;
  bool _disposed = false;

  /// Loads genres + the unfiltered catalogue (movies already in theatres;
  /// upcoming releases live in the Estrenos screen).
  Future<void> init() async {
    _setStatus(ViewStatus.loading);
    try {
      final results = await Future.wait([
        _service.fetchGenres(),
        _service.fetchMovies(upcoming: false),
      ]);
      genres = results[0] as List<Genre>;
      final page = results[1] as PagedResult<Movie>;
      movies = page.items;
      total = page.total;
      // Prefer a movie already in theatres over an upcoming release.
      featured = movies.isEmpty
          ? null
          : movies.firstWhere((m) => !m.isUpcoming, orElse: () => movies.first);
      years = movies.map((m) => m.year).toSet().toList()..sort((a, b) => b.compareTo(a));
      errorMessage = null;
      _setStatus(movies.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.message;
      _setStatus(ViewStatus.error);
    }
  }

  /// Reloads the grid with the current filters. With text it uses
  /// GET /movies/search (best matches first); without text, GET /movies.
  Future<void> load() async {
    final requestId = ++_requestId;
    _setStatus(ViewStatus.loading);
    try {
      final page = isSearching
          ? await _service.searchMovies(
              query: query,
              genreSlug: genreSlug,
              year: year,
              upcoming: false,
              sort: sort,
            )
          : await _service.fetchMovies(
              genreSlug: genreSlug,
              year: year,
              upcoming: false,
              sort: sort,
            );
      if (requestId != _requestId) return; // a newer request superseded this one
      movies = page.items;
      total = page.total;
      errorMessage = null;
      _setStatus(movies.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _setStatus(ViewStatus.error);
    }
  }

  void onQueryChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      query = value.trim();
      load();
    });
  }

  void setGenre(String? slug) {
    genreSlug = slug;
    load();
  }

  void setYear(int? value) {
    year = value;
    load();
  }

  void setSort(MovieSort? value) {
    sort = value;
    load();
  }

  /// Vuelve a la cartelera completa: sin texto, género, año ni orden.
  Future<void> clearFilters() {
    _debounceTimer?.cancel();
    query = '';
    genreSlug = null;
    year = null;
    sort = null;
    filtersVersion++;
    return load();
  }

  Future<void> retry() => isBootstrapped ? load() : init();

  void _setStatus(ViewStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    super.dispose();
  }
}
