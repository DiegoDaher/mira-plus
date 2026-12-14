import '../../../core/api/api_client.dart';
import '../models/digital_ticket.dart';

/// PLUS · the signed QR of the user's own reservations.
class TicketService {
  TicketService(this._api);

  final ApiClient _api;

  /// 403 if it belongs to another account, 422 if the reservation was cancelled.
  Future<DigitalTicket> fetchTicket(int reservationId) async {
    final json = await _api.get('/reservations/$reservationId/ticket') as Map<String, dynamic>;
    return DigitalTicket.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Every ticket that can still be used, soonest first.
  Future<List<DigitalTicket>> fetchWallet() async {
    final json = await _api.get('/reservations/me/tickets') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(DigitalTicket.fromJson)
        .toList();
  }
}
