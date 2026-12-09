import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../models/genre.dart';
import '../models/movie.dart';
import '../models/movie_sort.dart';

/// Talks to /movies and /genres. The only layer that knows the endpoints.
class MovieService {
  MovieService(this._api);

  final ApiClient _api;

  Future<PagedResult<Movie>> fetchMovies({
    String? query,
    String? genreSlug,
    int? year,
    bool? upcoming,
    MovieSort? sort,
    int page = 1,
  }) async {
    final json = await _api.get('/movies', query: {
      'q': query,
      'genre': genreSlug,
      'year': year,
      'upcoming': upcoming,
      'sort': sort?.apiValue,
      'page': page,
    }) as Map<String, dynamic>;
    return PagedResult.fromJson(json, Movie.fromJson);
  }

  /// GET /movies/search: texto obligatorio, coincidencia parcial y, salvo que se
  /// pida otro orden, los títulos que empiezan con el texto primero.
  Future<PagedResult<Movie>> searchMovies({
    required String query,
    String? genreSlug,
    int? year,
    bool? upcoming,
    MovieSort? sort,
    int page = 1,
  }) async {
    final json = await _api.get('/movies/search', query: {
      'q': query,
      'genre': genreSlug,
      'year': year,
      'upcoming': upcoming,
      'sort': sort?.apiValue,
      'page': page,
    }) as Map<String, dynamic>;
    return PagedResult.fromJson(json, Movie.fromJson);
  }

  Future<Movie> fetchMovie(int id) async {
    final json = await _api.get('/movies/$id') as Map<String, dynamic>;
    return Movie.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<List<Genre>> fetchGenres() async {
    final json = await _api.get('/genres') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>).cast<Map<String, dynamic>>().map(Genre.fromJson).toList();
  }
}
