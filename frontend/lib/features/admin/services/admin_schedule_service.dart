import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../../../core/utils/date_format.dart';
import '../../events/models/cinema_event.dart';
import '../models/admin_models.dart';

/// Requirement 17: showtimes and events (what is on and when).
class AdminScheduleService {
  AdminScheduleService(this._api);

  final ApiClient _api;

  /// GET /admin/showtimes: without [date] only upcoming ones.
  Future<PagedResult<AdminShowtime>> fetchShowtimes({
    int? cinemaId,
    int? movieId,
    DateTime? date,
    int page = 1,
  }) async {
    final json = await _api.get(
      '/admin/showtimes',
      query: {
        'cinemaId': cinemaId,
        'movieId': movieId,
        'date': date == null ? null : DateFormatEs.isoDay(date),
        'page': page,
        'perPage': 50,
      },
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, AdminShowtime.fromJson);
  }

  Future<AdminShowtime> fetchShowtime(int id) async {
    final json = await _api.get('/showtimes/$id') as Map<String, dynamic>;
    return AdminShowtime.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// 422 on startsAt when it overlaps another showtime of the room or is in the past.
  Future<AdminShowtime> saveShowtime(Map<String, dynamic> body, {int? id}) async {
    final json =
        (id == null
                ? await _api.post('/showtimes', body: body)
                : await _api.patch('/showtimes/$id', body: body))
            as Map<String, dynamic>;
    return AdminShowtime.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteShowtime(int id) => _api.delete('/showtimes/$id');

  /// Every event, finished ones included.
  Future<PagedResult<CinemaEvent>> fetchEvents({int page = 1}) async {
    final json = await _api.get(
      '/events',
      query: {'includePast': true, 'page': page, 'perPage': 50},
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, CinemaEvent.fromJson);
  }

  Future<CinemaEvent> fetchEvent(int id) async {
    final json = await _api.get('/events/$id') as Map<String, dynamic>;
    return CinemaEvent.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<CinemaEvent> saveEvent(Map<String, dynamic> body, {int? id}) async {
    final json =
        (id == null
                ? await _api.post('/events', body: body)
                : await _api.patch('/events/$id', body: body))
            as Map<String, dynamic>;
    return CinemaEvent.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteEvent(int id) => _api.delete('/events/$id');
}
