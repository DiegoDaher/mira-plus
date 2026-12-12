import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/digital_ticket.dart';
import '../services/ticket_service.dart';
import 'ticket_wallet_view_model.dart';

/// PLUS · one ticket at full screen (/plus/boleto/:id).
/// Asks the API for the fresh QR; without connection it uses the copy of the wallet.
class TicketQrViewModel extends ChangeNotifier {
  TicketQrViewModel(this._service, this._wallet, this.reservationId);

  final TicketService _service;
  final TicketWalletViewModel _wallet;
  final int reservationId;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  DigitalTicket? ticket;

  /// The ticket on screen is the saved copy (no connection).
  bool offline = false;
  bool _disposed = false;

  DateTime now() => _wallet.now();

  Future<void> load() async {
    if (ticket == null) _set(ViewStatus.loading);
    try {
      ticket = await _service.fetchTicket(reservationId);
      offline = false;
      errorMessage = null;
      _set(ViewStatus.ready);
    } on ApiException catch (e) {
      final saved = _wallet.byId(reservationId);
      if (e.isNetworkError && saved != null) {
        ticket = saved;
        offline = true;
        _set(ViewStatus.ready);
        return;
      }
      errorMessage = e.isNotFound
          ? 'Esta reserva no existe.'
          : e.isForbidden
          ? 'Este boleto pertenece a otra cuenta.'
          : e.message;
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
