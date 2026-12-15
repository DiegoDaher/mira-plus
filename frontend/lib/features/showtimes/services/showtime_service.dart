import '../../../core/api/api_client.dart';
import '../../../core/utils/date_format.dart';
import '../models/showtime.dart';

/// Talks to /showtimes. Public endpoints: no session needed.
class ShowtimeService {
  ShowtimeService(this._api);

  final ApiClient _api;

  /// Showtimes of a movie or a cinema on a local [date].
  Future<List<Showtime>> fetchShowtimes({int? movieId, int? cinemaId, DateTime? date}) async {
    final json = await _api.get(
      '/showtimes',
      query: {
        'movieId': movieId,
        'cinemaId': cinemaId,
        'date': date == null ? null : DateFormatEs.isoDay(date),
      },
    ) as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(Showtime.fromJson)
        .toList();
  }

  Future<Showtime> fetchShowtime(int id) async {
    final json = await _api.get('/showtimes/$id') as Map<String, dynamic>;
    return Showtime.fromJson(json['data'] as Map<String, dynamic>);
  }
}
