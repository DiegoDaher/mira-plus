import '../../../core/api/api_client.dart';
import '../../cinemas/models/cinema.dart';
import '../models/admin_models.dart';

/// Requirement 17: cinemas, their rooms and each room's seat layout.
class AdminVenueService {
  AdminVenueService(this._api);

  final ApiClient _api;

  Future<List<Cinema>> fetchCinemas() async {
    final json = await _api.get('/cinemas') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(Cinema.fromJson)
        .toList();
  }

  /// With its rooms and their capacity.
  Future<Cinema> fetchCinema(int id) async {
    final json = await _api.get('/cinemas/$id') as Map<String, dynamic>;
    return Cinema.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<Cinema> saveCinema(Map<String, dynamic> body, {int? id}) async {
    final json =
        (id == null
                ? await _api.post('/cinemas', body: body)
                : await _api.patch('/cinemas/$id', body: body))
            as Map<String, dynamic>;
    return Cinema.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCinema(int id) => _api.delete('/cinemas/$id');

  Future<AdminRoom> fetchRoom(int id) async {
    final json = await _api.get('/admin/rooms/$id') as Map<String, dynamic>;
    return AdminRoom.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// POST /cinemas/:cinemaId/rooms: the room and its generated seats.
  Future<AdminRoom> createRoom(
    int cinemaId, {
    required String name,
    required RoomFormat format,
    required RoomLayout layout,
  }) async {
    final json = await _api.post(
      '/cinemas/$cinemaId/rooms',
      body: {'name': name, 'format': format.label, ...layout.toJson()},
    ) as Map<String, dynamic>;
    return AdminRoom.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<AdminRoom> updateRoom(int id, {required String name, required RoomFormat format}) async {
    final json = await _api.patch(
      '/rooms/$id',
      body: {'name': name, 'format': format.label},
    ) as Map<String, dynamic>;
    return AdminRoom.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// PUT /rooms/:id/seats. 409 while the room has upcoming showtimes.
  Future<AdminRoom> replaceSeats(int id, RoomLayout layout) async {
    final json = await _api.put('/rooms/$id/seats', body: layout.toJson()) as Map<String, dynamic>;
    return AdminRoom.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteRoom(int id) => _api.delete('/rooms/$id');
}
