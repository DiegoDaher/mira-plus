import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../models/review.dart';

/// Talks to /reviews. Reading is public; writing needs the session token.
class ReviewService {
  ReviewService(this._api);

  final ApiClient _api;

  /// Newest first. Filter by movie (detail) or by author (your own review).
  Future<PagedResult<Review>> fetchReviews({int? movieId, int? userId, int page = 1, int? perPage}) async {
    final json = await _api.get('/reviews', query: {
      'movieId': movieId,
      'userId': userId,
      'page': page,
      'perPage': perPage,
    }) as Map<String, dynamic>;
    return PagedResult.fromJson(json, Review.fromJson);
  }

  /// 201 · 409 if you already reviewed this movie · 422 for rating/comment.
  Future<Review> create({required int movieId, required int rating, required String comment}) async {
    final json = await _api.post('/reviews', body: {
      'movieId': movieId,
      'rating': rating,
      'comment': comment,
    }) as Map<String, dynamic>;
    return Review.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Only the author (403 otherwise).
  Future<Review> update(int id, {int? rating, String? comment}) async {
    final json = await _api.patch('/reviews/$id', body: {
      'rating': ?rating,
      'comment': ?comment,
    }) as Map<String, dynamic>;
    return Review.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// The author or an admin (403 otherwise).
  Future<void> delete(int id) => _api.delete('/reviews/$id');
}
