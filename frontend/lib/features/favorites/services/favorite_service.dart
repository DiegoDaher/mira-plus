import '../../../core/api/api_client.dart';
import '../../movies/models/movie.dart';

/// Talks to /favorites (always the logged-in user's list; the token identifies them).
class FavoriteService {
  FavoriteService(this._api);

  final ApiClient _api;

  /// Most recently added first.
  Future<List<Movie>> fetchFavorites() async {
    final json = await _api.get('/favorites') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>).cast<Map<String, dynamic>>().map(Movie.fromJson).toList();
  }

  /// 201 · 409 if it was already a favorite · 422 if the movie does not exist.
  Future<void> add(int movieId) => _api.post('/favorites', body: {'movieId': movieId});

  /// 204 · 404 if it was not a favorite.
  Future<void> remove(int movieId) => _api.delete('/favorites/$movieId');
}
