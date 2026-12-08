import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../models/cinema_event.dart';

/// Talks to /events. Public endpoints: no session needed.
class EventService {
  EventService(this._api);

  final ApiClient _api;

  Future<PagedResult<CinemaEvent>> fetchEvents({EventType? type, int page = 1}) async {
    final json = await _api.get('/events', query: {
      'type': type?.apiValue,
      'page': page,
    }) as Map<String, dynamic>;
    return PagedResult.fromJson(json, CinemaEvent.fromJson);
  }

  Future<CinemaEvent> fetchEvent(int id) async {
    final json = await _api.get('/events/$id') as Map<String, dynamic>;
    return CinemaEvent.fromJson(json['data'] as Map<String, dynamic>);
  }
}
