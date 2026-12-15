import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/view_models/session_view_model.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';

/// App-wide avisos (requirement 16): /avisos and the bell badge read from here.
///
/// Follows the session like FavoritesViewModel: loads on login, clears on logout.
/// Reading and deleting are optimistic and roll back if the API fails.
class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel(this._service, this._session, {DateTime Function()? clock})
    : now = clock ?? DateTime.now {
    _session.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  final NotificationService _service;
  final SessionViewModel _session;

  /// Injectable for tests (groups «Hoy» / «Anteriores»).
  final DateTime Function() now;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<AppNotification> items = const [];
  int unread = 0;

  int? _userId;
  int _requestId = 0;
  bool _disposed = false;

  bool get isSignedIn => _session.isAuthenticated;

  /// Notices created today (local time), newest first.
  List<AppNotification> get today => items.where(_isToday).toList();

  List<AppNotification> get earlier => items.where((n) => !_isToday(n)).toList();

  bool _isToday(AppNotification n) {
    final t = now();
    return n.createdAt.year == t.year && n.createdAt.month == t.month && n.createdAt.day == t.day;
  }

  void _onSessionChanged() {
    final userId = _session.isAuthenticated ? _session.user?.id : null;
    if (userId == _userId) return;
    _userId = userId;
    if (userId == null) {
      _requestId++;
      items = const [];
      unread = 0;
      errorMessage = null;
      _set(ViewStatus.initial);
    } else {
      load();
    }
  }

  Future<void> load() async {
    if (!isSignedIn) return;
    final requestId = ++_requestId;
    if (items.isEmpty) _set(ViewStatus.loading);
    try {
      // The list first: reading it creates the reservation reminders the count includes.
      final list = await _service.fetch();
      final count = await _service.unreadCount();
      if (requestId != _requestId) return;
      items = list;
      unread = count;
      errorMessage = null;
      _set(items.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _set(items.isEmpty ? ViewStatus.error : status);
    }
  }

  /// Returns an error message to show, or `null` if it worked.
  Future<String?> markRead(AppNotification notice) async {
    if (notice.isRead) return null;
    final before = items;
    final beforeUnread = unread;
    items = [for (final n in items) n.id == notice.id ? n.markedRead(now()) : n];
    unread = (unread - 1).clamp(0, unread);
    _notify();
    try {
      await _service.markRead(notice.id);
      return null;
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      items = before;
      unread = beforeUnread;
      _notify();
      return e.message;
    }
  }

  Future<String?> markAllRead() async {
    if (unread == 0 && items.every((n) => n.isRead)) return null;
    final before = items;
    final beforeUnread = unread;
    final at = now();
    items = [for (final n in items) n.markedRead(at)];
    unread = 0;
    _notify();
    try {
      await _service.markAllRead();
      return null;
    } on ApiException catch (e) {
      items = before;
      unread = beforeUnread;
      _notify();
      return e.message;
    }
  }

  Future<String?> remove(AppNotification notice) async {
    final before = items;
    final beforeUnread = unread;
    items = items.where((n) => n.id != notice.id).toList();
    if (!notice.isRead) unread = (unread - 1).clamp(0, unread);
    _set(items.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    try {
      await _service.remove(notice.id);
      return null;
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      items = before;
      unread = beforeUnread;
      _set(items.isEmpty ? ViewStatus.empty : ViewStatus.ready);
      return e.message;
    }
  }

  void _set(ViewStatus value) {
    status = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
