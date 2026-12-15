import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/reservation.dart';
import '../services/reservation_service.dart';

/// "Mis reservas": upcoming or past/cancelled tickets of the signed-in user.
class MyReservationsViewModel extends ChangeNotifier {
  MyReservationsViewModel(this._service);

  final ReservationService _service;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Reservation> reservations = const [];
  ReservationScope scope = ReservationScope.upcoming;

  /// The reservation being cancelled (its button shows a spinner).
  int? cancellingId;

  int _requestId = 0;
  bool _disposed = false;

  Future<void> load() async {
    final requestId = ++_requestId;
    _set(ViewStatus.loading);
    try {
      final result = await _service.fetchMine(scope);
      if (requestId != _requestId) return;
      reservations = result;
      errorMessage = null;
      _set(result.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  Future<void> setScope(ReservationScope value) {
    scope = value;
    return load();
  }

  /// Cancels and removes it from "Próximas" without reloading the screen.
  /// Returns an error message, or null when it worked.
  Future<String?> cancel(Reservation reservation) async {
    cancellingId = reservation.id;
    _notify();
    try {
      await _service.cancel(reservation.id);
      reservations = reservations.where((r) => r.id != reservation.id).toList();
      cancellingId = null;
      _set(reservations.isEmpty ? ViewStatus.empty : ViewStatus.ready);
      return null;
    } on ApiException catch (e) {
      cancellingId = null;
      _notify();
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
    super.dispose();
  }
}

/// One reservation (the ticket screen after booking, or from "Mis reservas").
class ReservationDetailViewModel extends ChangeNotifier {
  ReservationDetailViewModel(this._service, this.reservationId);

  final ReservationService _service;
  final int reservationId;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  Reservation? reservation;
  bool cancelling = false;
  bool _disposed = false;

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      reservation = await _service.fetchReservation(reservationId);
      errorMessage = null;
      _set(ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.isNotFound
          ? 'Esta reserva no existe.'
          : e.isForbidden
          ? 'Esta reserva pertenece a otra cuenta.'
          : e.message;
      _set(ViewStatus.error);
    }
  }

  /// Returns an error message, or null when it worked.
  Future<String?> cancel() async {
    final current = reservation;
    if (current == null) return null;
    cancelling = true;
    _notify();
    try {
      reservation = await _service.cancel(current.id);
      cancelling = false;
      _notify();
      return null;
    } on ApiException catch (e) {
      cancelling = false;
      _notify();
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
    super.dispose();
  }
}
