import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/cinema_event.dart';
import '../services/event_service.dart';

/// Upcoming events, optionally filtered by type.
class EventsViewModel extends ChangeNotifier {
  EventsViewModel(this._service);

  final EventService _service;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<CinemaEvent> events = const [];
  EventType? type;

  int _requestId = 0;
  bool _disposed = false;

  Future<void> load() async {
    final requestId = ++_requestId;
    _set(ViewStatus.loading);
    try {
      final page = await _service.fetchEvents(type: type);
      if (requestId != _requestId) return; // a newer filter superseded this one
      events = page.items;
      errorMessage = null;
      _set(events.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  Future<void> setType(EventType? value) {
    type = value;
    return load();
  }

  void _set(ViewStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class EventDetailViewModel extends ChangeNotifier {
  EventDetailViewModel(this._service, this.eventId);

  final EventService _service;
  final int eventId;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  CinemaEvent? event;
  bool _disposed = false;

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      event = await _service.fetchEvent(eventId);
      errorMessage = null;
      _set(ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.isNotFound ? 'Este evento no existe o ya fue retirado.' : e.message;
      _set(ViewStatus.error);
    }
  }

  void _set(ViewStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
