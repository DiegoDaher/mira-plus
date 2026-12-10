import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../../reservations/models/reservation.dart';
import '../models/admin_models.dart';

/// Requirement 17: accounts, reservations, review moderation and the overview.
class AdminPeopleService {
  AdminPeopleService(this._api);

  final ApiClient _api;

  Future<AdminStats> fetchStats() async {
    final json = await _api.get('/admin/stats') as Map<String, dynamic>;
    return AdminStats.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<PagedResult<AdminUser>> fetchUsers({String? query, String? role, int page = 1}) async {
    final json = await _api.get(
      '/admin/users',
      query: {'q': query, 'role': role, 'page': page},
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, AdminUser.fromJson);
  }

  /// 422 when it is the admin's own account.
  Future<AdminUser> updateRole(int id, String role) async {
    final json =
        await _api.patch('/admin/users/$id/role', body: {'role': role}) as Map<String, dynamic>;
    return AdminUser.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// [query]: ticket code or the buyer's email.
  Future<PagedResult<AdminReservation>> fetchReservations({
    String? query,
    ReservationStatus? status,
    int page = 1,
  }) async {
    final json = await _api.get(
      '/admin/reservations',
      query: {'q': query, 'status': status?.name, 'page': page},
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, AdminReservation.fromJson);
  }

  /// Frees the seats; 409 if it was already cancelled, 422 if the showtime started.
  Future<void> cancelReservation(int id) => _api.patch('/admin/reservations/$id/cancel');

  /// [query]: text of the comment.
  Future<PagedResult<AdminReview>> fetchReviews({String? query, int? rating, int page = 1}) async {
    final json = await _api.get(
      '/admin/reviews',
      query: {'q': query, 'rating': rating, 'page': page},
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, AdminReview.fromJson);
  }

  Future<void> deleteReview(int id) => _api.delete('/reviews/$id');
}
