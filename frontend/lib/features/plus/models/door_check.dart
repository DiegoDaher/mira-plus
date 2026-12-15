import '../../../core/api/api_exception.dart';
import '../../reservations/models/reservation.dart';
import '../../showtimes/models/showtime.dart';

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

/// Result of validating a ticket at the door (`ticket_scans.result`).
enum ScanResult {
  valid('valid', 'Válido'),
  alreadyUsed('already_used', 'Ya usado'),
  cancelled('cancelled', 'Cancelado'),
  tooEarly('too_early', 'Aún no abre'),
  expired('expired', 'Vencido'),
  invalid('invalid', 'Inválido');

  const ScanResult(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ScanResult fromApi(String? value) =>
      values.firstWhere((r) => r.apiValue == value, orElse: () => ScanResult.invalid);
}

/// What the door shows for a ticket (POST /admin/tickets/verify and /check-in):
/// whose it is, for which showtime, and whether it can enter.
class DoorCheck {
  const DoorCheck({
    required this.result,
    required this.message,
    required this.reservation,
    this.buyerName,
    this.checkedInAt,
    this.checkedInByName,
  });

  final ScanResult result;
  final String message;
  final Reservation reservation;
  final String? buyerName;
  final DateTime? checkedInAt;
  final String? checkedInByName;

  bool get canEnter => result == ScanResult.valid;

  factory DoorCheck.fromJson(Map<String, dynamic> json) {
    final reservation = json['reservation'] as Map<String, dynamic>;
    final user = reservation['user'] as Map<String, dynamic>? ?? const {};
    return DoorCheck(
      result: ScanResult.fromApi(json['result'] as String?),
      message: json['message'] as String? ?? '',
      reservation: Reservation.fromJson(reservation),
      buyerName: user['fullName'] as String?,
      checkedInAt: _date(json['checkedInAt']),
      checkedInByName: json['checkedInByName'] as String?,
    );
  }
}

/// A ticket the API turned away: 409 already used, 422 forged / cancelled / too early /
/// expired, 404 unknown code. The rule of `errors[0]` says which.
class DoorRejection {
  const DoorRejection({required this.result, required this.message, this.checkedInAt});

  final ScanResult result;
  final String message;
  final DateTime? checkedInAt;

  factory DoorRejection.fromApi(ApiException e) {
    final rule = e.errors.isEmpty ? null : e.errors.first.rule;
    final message = e.isValidation && e.errors.isNotEmpty ? e.errors.first.message : e.message;
    return DoorRejection(
      result: e.isConflict ? ScanResult.alreadyUsed : ScanResult.fromApi(rule),
      message: message,
    );
  }
}

/// One row of the access log (GET /admin/ticket-scans).
class TicketScanEntry {
  const TicketScanEntry({
    required this.id,
    required this.result,
    required this.byCode,
    required this.createdAt,
    this.scannerName,
    this.reservation,
    this.buyerName,
  });

  final int id;
  final ScanResult result;

  /// Typed by hand instead of read by the camera.
  final bool byCode;
  final DateTime createdAt;
  final String? scannerName;

  /// Null when the QR or code matched no reservation.
  final Reservation? reservation;
  final String? buyerName;

  factory TicketScanEntry.fromJson(Map<String, dynamic> json) {
    final reservation = json['reservation'] as Map<String, dynamic>?;
    final scanner = json['scanner'] as Map<String, dynamic>?;
    final buyer = reservation?['user'] as Map<String, dynamic>?;
    return TicketScanEntry(
      id: (json['id'] as num).toInt(),
      result: ScanResult.fromApi(json['result'] as String?),
      byCode: json['method'] == 'code',
      createdAt: _date(json['createdAt'])!,
      scannerName: scanner?['fullName'] as String?,
      reservation: reservation == null ? null : Reservation.fromJson(reservation),
      buyerName: buyer?['fullName'] as String?,
    );
  }
}

/// Attendance of a showtime (GET /admin/tickets/attendance).
class ShowtimeAttendance {
  const ShowtimeAttendance({
    required this.showtime,
    required this.reservations,
    required this.checkedIn,
    required this.seatsSold,
    required this.seatsCheckedIn,
  });

  final Showtime showtime;
  final int reservations;
  final int checkedIn;
  final int seatsSold;
  final int seatsCheckedIn;

  double get progress => seatsSold == 0 ? 0 : seatsCheckedIn / seatsSold;

  factory ShowtimeAttendance.fromJson(Map<String, dynamic> json) => ShowtimeAttendance(
    showtime: Showtime.fromJson(json),
    reservations: (json['reservationsCount'] as num?)?.toInt() ?? 0,
    checkedIn: (json['checkedInCount'] as num?)?.toInt() ?? 0,
    seatsSold: (json['seatsSold'] as num?)?.toInt() ?? 0,
    seatsCheckedIn: (json['seatsCheckedIn'] as num?)?.toInt() ?? 0,
  );
}
