import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../showtimes/models/showtime.dart';
import '../models/reservation.dart';
import '../services/reservation_service.dart';

/// Requirement 15: pick up to [maxSeats] seats of a showtime and confirm.
class SeatSelectionViewModel extends ChangeNotifier {
  SeatSelectionViewModel(this._service, this.showtimeId);

  /// Same limit as the API (MAX_SEATS_PER_RESERVATION).
  static const maxSeats = 8;

  final ReservationService _service;
  final int showtimeId;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  SeatMap? map;

  /// Seats picked by the user, kept in row/number order.
  List<MapSeat> selected = const [];

  bool submitting = false;

  /// Shown above the summary: a 409 (seats taken meanwhile) or another failure.
  String? notice;
  bool noticeIsConflict = false;

  bool _disposed = false;

  bool get canConfirm => selected.isNotEmpty && !submitting;
  bool isSelected(MapSeat seat) => selected.any((s) => s.id == seat.id);
  double get total => selected.fold(0, (sum, s) => sum + s.price);
  String get totalLabel => formatMxn(total);

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      map = await _service.fetchSeatMap(showtimeId);
      errorMessage = null;
      _set(ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.isNotFound ? 'Esta función no existe o ya no está disponible.' : e.message;
      _set(ViewStatus.error);
    }
  }

  void toggle(MapSeat seat) {
    if (seat.taken || submitting) return;
    if (isSelected(seat)) {
      selected = selected.where((s) => s.id != seat.id).toList();
    } else if (selected.length >= maxSeats) {
      _notice('Puedes reservar hasta $maxSeats asientos por compra.');
      return;
    } else {
      selected = [...selected, seat]..sort(_bySeat);
    }
    notice = null;
    _notify();
  }

  /// Returns the reservation, or null when it failed (see [notice]).
  /// On a 409 the map is re-read and the seats that were taken are unselected.
  Future<Reservation?> confirm() async {
    if (!canConfirm) return null;
    submitting = true;
    notice = null;
    _notify();
    try {
      final reservation = await _service.createReservation(
        showtimeId,
        selected.map((s) => s.id).toList(),
      );
      submitting = false;
      _notify();
      return reservation;
    } on ApiException catch (e) {
      submitting = false;
      if (e.isConflict) {
        await _reloadKeepingSelection();
        _notice(e.message, conflict: true);
      } else {
        _notice(e.message);
      }
      return null;
    }
  }

  Future<void> _reloadKeepingSelection() async {
    try {
      final fresh = await _service.fetchSeatMap(showtimeId);
      map = fresh;
      final free = {for (final s in fresh.seats.where((s) => !s.taken)) s.id: s};
      selected = [
        for (final s in selected)
          if (free.containsKey(s.id)) free[s.id]!,
      ];
    } on ApiException {
      // Keep the current map; the notice already explains the problem.
    }
  }

  static int _bySeat(MapSeat a, MapSeat b) {
    final row = a.row.compareTo(b.row);
    return row != 0 ? row : a.number.compareTo(b.number);
  }

  void _notice(String message, {bool conflict = false}) {
    notice = message;
    noticeIsConflict = conflict;
    _notify();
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
