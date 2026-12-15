import 'package:material_ui/material_ui.dart';

import '../../showtimes/models/showtime.dart';

/// Seat types (`seats.type`). VIP adds a surcharge; accessible marks wheelchair spaces.
enum SeatType {
  standard('standard', 'Estándar', null),
  vip('vip', 'VIP', Icons.star_rounded),
  accessible('accessible', 'Accesible', Icons.accessible);

  const SeatType(this.apiValue, this.label, this.icon);

  final String apiValue;
  final String label;
  final IconData? icon;

  static SeatType fromApi(String? value) =>
      values.firstWhere((t) => t.apiValue == value, orElse: () => SeatType.standard);
}

/// One seat of a showtime's map (GET /showtimes/:id/seats).
class MapSeat {
  const MapSeat({
    required this.id,
    required this.row,
    required this.number,
    required this.type,
    required this.price,
    required this.taken,
  });

  final int id;
  final String row;
  final int number;
  final SeatType type;
  final double price;
  final bool taken;

  String get label => '$row$number';

  factory MapSeat.fromJson(Map<String, dynamic> json) => MapSeat(
    id: (json['id'] as num).toInt(),
    row: json['row'] as String,
    number: (json['number'] as num).toInt(),
    type: SeatType.fromApi(json['type'] as String?),
    price: (json['price'] as num).toDouble(),
    taken: json['status'] == 'taken',
  );
}

/// The room layout of a showtime with prices and availability.
class SeatMap {
  const SeatMap({
    required this.showtime,
    required this.rows,
    required this.columns,
    required this.prices,
    required this.seats,
  });

  final Showtime showtime;
  final List<String> rows;
  final int columns;
  final Map<SeatType, double> prices;
  final List<MapSeat> seats;

  MapSeat? seatAt(String row, int number) {
    for (final s in seats) {
      if (s.row == row && s.number == number) return s;
    }
    return null;
  }

  int get availableCount => seats.where((s) => !s.taken).length;

  factory SeatMap.fromJson(Map<String, dynamic> json) {
    final prices = (json['prices'] as Map<String, dynamic>? ?? const {});
    return SeatMap(
      showtime: Showtime.fromJson(json['showtime'] as Map<String, dynamic>),
      rows: (json['rows'] as List<dynamic>).cast<String>(),
      columns: (json['columns'] as num).toInt(),
      prices: {
        for (final e in prices.entries) SeatType.fromApi(e.key): (e.value as num).toDouble(),
      },
      seats: (json['seats'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(MapSeat.fromJson)
          .toList(),
    );
  }
}

enum ReservationStatus { confirmed, cancelled }

/// A simulated booking (POST /reservations, GET /reservations/me).
class Reservation {
  const Reservation({
    required this.id,
    required this.code,
    required this.status,
    required this.total,
    required this.seats,
    required this.showtime,
    this.createdAt,
    this.cancelledAt,
    this.checkedInAt,
  });

  final int id;

  /// Ticket code, e.g. "MP-7F3K2".
  final String code;
  final ReservationStatus status;
  final double total;

  /// Seat labels, e.g. ["E6", "E7"] (kept after a cancellation).
  final List<String> seats;
  final Showtime showtime;
  final DateTime? createdAt;
  final DateTime? cancelledAt;

  /// PLUS: when the ticket was validated at the door (null = not yet).
  final DateTime? checkedInAt;

  bool get isCheckedIn => checkedInAt != null;

  bool get isCancelled => status == ReservationStatus.cancelled;

  /// Confirmed and still ahead: it can be cancelled.
  bool isUpcoming([DateTime? now]) =>
      !isCancelled && showtime.startsAt.isAfter(now ?? DateTime.now());

  String get totalLabel => formatMxn(total);

  String get ticketsLabel => '${seats.length} ${seats.length == 1 ? 'boleto' : 'boletos'}';

  Reservation copyWith({ReservationStatus? status, DateTime? cancelledAt}) => Reservation(
    id: id,
    code: code,
    status: status ?? this.status,
    total: total,
    seats: seats,
    showtime: showtime,
    createdAt: createdAt,
    cancelledAt: cancelledAt ?? this.cancelledAt,
    checkedInAt: checkedInAt,
  );

  static DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

  factory Reservation.fromJson(Map<String, dynamic> json) => Reservation(
    id: (json['id'] as num).toInt(),
    code: json['code'] as String,
    status: json['status'] == 'cancelled'
        ? ReservationStatus.cancelled
        : ReservationStatus.confirmed,
    total: (json['total'] as num).toDouble(),
    seats: (json['seats'] as List<dynamic>? ?? const []).cast<String>(),
    showtime: Showtime.fromJson(json['showtime'] as Map<String, dynamic>),
    createdAt: _date(json['createdAt']),
    cancelledAt: _date(json['cancelledAt']),
    checkedInAt: _date(json['checkedInAt']),
  );
}
