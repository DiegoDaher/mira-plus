import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../../movies/models/movie.dart';
import '../models/admin_models.dart';

/// Requirement 17: movies and genres from the admin panel.
/// Reads use the public endpoints; writes need the admin role (403 otherwise).
class AdminCatalogService {
  AdminCatalogService(this._api);

  final ApiClient _api;

  Future<PagedResult<Movie>> fetchMovies({String? query, bool? upcoming, int page = 1}) async {
    final json = await _api.get(
      '/movies',
      query: {'q': query, 'upcoming': upcoming, 'page': page, 'perPage': 30},
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, Movie.fromJson);
  }

  /// Every movie, for selectors (showtimes, events). Pages of 50.
  Future<List<Movie>> fetchAllMovies() async {
    final all = <Movie>[];
    var page = 1;
    while (true) {
      final json =
          await _api.get('/movies', query: {'page': page, 'perPage': 50}) as Map<String, dynamic>;
      final result = PagedResult.fromJson(json, Movie.fromJson);
      all.addAll(result.items);
      if (!result.hasMore) return all..sort((a, b) => a.title.compareTo(b.title));
      page++;
    }
  }

  Future<Movie> fetchMovie(int id) async {
    final json = await _api.get('/movies/$id') as Map<String, dynamic>;
    return Movie.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// POST /movies (no [id]) or PATCH /movies/:id.
  Future<Movie> saveMovie(Map<String, dynamic> body, {int? id}) async {
    final json =
        (id == null
                ? await _api.post('/movies', body: body)
                : await _api.patch('/movies/$id', body: body))
            as Map<String, dynamic>;
    return Movie.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// 409 while it has confirmed reservations for upcoming showtimes.
  Future<void> deleteMovie(int id) => _api.delete('/movies/$id');

  Future<List<AdminGenre>> fetchGenres() async {
    final json = await _api.get('/genres') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(AdminGenre.fromJson)
        .toList();
  }

  Future<AdminGenre> saveGenre(String name, {int? id}) async {
    final body = {'name': name};
    final json =
        (id == null
                ? await _api.post('/genres', body: body)
                : await _api.patch('/genres/$id', body: body))
            as Map<String, dynamic>;
    return AdminGenre.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// 409 while a movie uses it.
  Future<void> deleteGenre(int id) => _api.delete('/genres/$id');
}
