import '../../../core/utils/date_format.dart';
import '../../reservations/models/reservation.dart';

/// Where a ticket stands at the door, from the entry window the API signed.
enum TicketPhase {
  /// The door opens later (2 h before the showtime).
  notYet,

  /// It can enter now.
  open,

  /// It already entered (the QR is spent).
  used,

  /// The movie already ended.
  expired,
}

/// PLUS · boleto digital: a reservation plus its signed QR
/// (GET /reservations/:id/ticket, GET /reservations/me/tickets).
class DigitalTicket {
  const DigitalTicket({
    required this.reservation,
    required this.qrToken,
    required this.validFrom,
    required this.validUntil,
    required this.json,
  });

  final Reservation reservation;

  /// What the QR encodes: `MP1.<id>.<code>.<signature>`. Only the API can sign it.
  final String qrToken;
  final DateTime validFrom;
  final DateTime validUntil;

  /// The API response as it came, so the offline wallet can store it untouched.
  final Map<String, dynamic> json;

  int get id => reservation.id;

  TicketPhase phase([DateTime? now]) {
    final at = now ?? DateTime.now();
    if (reservation.isCheckedIn) return TicketPhase.used;
    if (at.isBefore(validFrom)) return TicketPhase.notYet;
    if (at.isAfter(validUntil)) return TicketPhase.expired;
    return TicketPhase.open;
  }

  /// One line for the ticket, e.g. «Acceso abierto hasta las 21:10».
  String phaseLabel([DateTime? now]) {
    final at = now ?? DateTime.now();
    switch (phase(at)) {
      case TicketPhase.notYet:
        final sameDay =
            at.year == validFrom.year && at.month == validFrom.month && at.day == validFrom.day;
        final when = sameDay
            ? 'a las ${DateFormatEs.time(validFrom)}'
            : 'el ${DateFormatEs.weekdayDay(validFrom)} a las ${DateFormatEs.time(validFrom)}';
        return 'El acceso abre $when';
      case TicketPhase.open:
        return 'Acceso abierto hasta las ${DateFormatEs.time(validUntil)}';
      case TicketPhase.used:
        return 'Entrada registrada a las ${DateFormatEs.time(reservation.checkedInAt!)}';
      case TicketPhase.expired:
        return 'La función terminó; este boleto venció';
    }
  }

  factory DigitalTicket.fromJson(Map<String, dynamic> json) {
    final ticket = json['ticket'] as Map<String, dynamic>;
    return DigitalTicket(
      reservation: Reservation.fromJson(json),
      qrToken: ticket['qrToken'] as String,
      validFrom: DateTime.parse(ticket['validFrom'] as String).toLocal(),
      validUntil: DateTime.parse(ticket['validUntil'] as String).toLocal(),
      json: json,
    );
  }
}
