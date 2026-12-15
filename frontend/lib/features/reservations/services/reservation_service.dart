import '../../../core/api/api_client.dart';
import '../models/reservation.dart';

/// Which tab of "Mis reservas" (`scope` of GET /reservations/me).
enum ReservationScope {
  upcoming('upcoming', 'Próximas'),
  past('past', 'Pasadas y canceladas');

  const ReservationScope(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Seat map (public) and reservations (need a session).
class ReservationService {
  ReservationService(this._api);

  final ApiClient _api;

  Future<SeatMap> fetchSeatMap(int showtimeId) async {
    final json = await _api.get('/showtimes/$showtimeId/seats') as Map<String, dynamic>;
    return SeatMap.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// 409 (ApiException.isConflict) when a seat was taken meanwhile.
  Future<Reservation> createReservation(int showtimeId, List<int> seatIds) async {
    final json = await _api.post(
      '/reservations',
      body: {'showtimeId': showtimeId, 'seatIds': seatIds},
    ) as Map<String, dynamic>;
    return Reservation.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<List<Reservation>> fetchMine(ReservationScope scope) async {
    final json = await _api.get(
      '/reservations/me',
      query: {'scope': scope.apiValue},
    ) as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(Reservation.fromJson)
        .toList();
  }

  Future<Reservation> fetchReservation(int id) async {
    final json = await _api.get('/reservations/$id') as Map<String, dynamic>;
    return Reservation.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<Reservation> cancel(int id) async {
    final json = await _api.patch('/reservations/$id/cancel') as Map<String, dynamic>;
    return Reservation.fromJson(json['data'] as Map<String, dynamic>);
  }
}
