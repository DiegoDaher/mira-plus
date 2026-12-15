import '../../../core/api/api_client.dart';
import '../models/app_notification.dart';

/// Talks to /notifications (always the logged-in user's avisos).
class NotificationService {
  NotificationService(this._api);

  final ApiClient _api;

  /// Newest first. The API also adds reminders for reservations in the next 24 h.
  Future<List<AppNotification>> fetch({int perPage = 50}) async {
    final json =
        await _api.get('/notifications', query: {'perPage': perPage}) as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(AppNotification.fromJson)
        .toList();
  }

  Future<int> unreadCount() async {
    final json = await _api.get('/notifications/unread-count') as Map<String, dynamic>;
    return (json['data'] as Map<String, dynamic>)['unread'] as int;
  }

  /// 200 · 403 if it is someone else's · 404 if it does not exist.
  Future<void> markRead(int id) => _api.patch('/notifications/$id/read');

  Future<void> markAllRead() => _api.patch('/notifications/read-all');

  /// 204.
  Future<void> remove(int id) => _api.delete('/notifications/$id');
}
