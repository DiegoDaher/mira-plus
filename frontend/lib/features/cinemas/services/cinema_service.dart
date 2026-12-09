import '../../../core/api/api_client.dart';
import '../models/cinema.dart';

/// Talks to /cinemas. Public endpoints: no session needed.
class CinemaService {
  CinemaService(this._api);

  final ApiClient _api;

  Future<List<Cinema>> fetchCinemas({String? city}) async {
    final json = await _api.get('/cinemas', query: {'city': city}) as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(Cinema.fromJson)
        .toList();
  }

  Future<Cinema> fetchCinema(int id) async {
    final json = await _api.get('/cinemas/$id') as Map<String, dynamic>;
    return Cinema.fromJson(json['data'] as Map<String, dynamic>);
  }
}
