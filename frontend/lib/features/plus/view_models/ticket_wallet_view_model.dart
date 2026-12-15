import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/view_models/session_view_model.dart';
import '../models/digital_ticket.dart';
import '../services/ticket_service.dart';
import '../services/ticket_wallet_store.dart';

/// PLUS · «Mis boletos digitales», app-wide (app.dart).
///
/// Follows the session like [FavoritesViewModel]: when someone logs in it shows the
/// tickets saved on the device at once and then syncs them with the API. Without
/// connection it keeps the saved copy ([offline]); on logout the copy is erased.
class TicketWalletViewModel extends ChangeNotifier {
  TicketWalletViewModel(this._service, this._store, this._session, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _session.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  final TicketService _service;
  final TicketWalletStore _store;
  final SessionViewModel _session;
  final DateTime Function() _clock;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<DigitalTicket> tickets = const [];

  /// When the tickets on screen were last synced with the API.
  DateTime? savedAt;

  /// The last sync failed for lack of connection: the saved copy is showing.
  bool offline = false;

  int? _userId;
  int _requestId = 0;
  bool _disposed = false;

  DateTime now() => _clock();

  DigitalTicket? byId(int reservationId) {
    for (final t in tickets) {
      if (t.id == reservationId) return t;
    }
    return null;
  }

  void _onSessionChanged() {
    final userId = _session.isAuthenticated ? _session.user?.id : null;
    if (userId == _userId) return;
    final previous = _userId;
    _userId = userId;
    _requestId++; // drop any response for the previous account
    tickets = const [];
    savedAt = null;
    offline = false;
    errorMessage = null;
    if (userId == null) {
      if (previous != null) _store.clear(previous);
      _set(ViewStatus.initial);
    } else {
      _open(userId);
    }
  }

  Future<void> _open(int userId) async {
    final requestId = _requestId;
    _set(ViewStatus.loading);
    final saved = await _store.load(userId);
    if (requestId != _requestId) return;
    if (saved != null) {
      tickets = _usable(saved.tickets);
      savedAt = saved.savedAt;
      _set(tickets.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    }
    await sync();
  }

  /// Asks the API for the tickets and saves them on the device.
  Future<void> sync() async {
    final userId = _userId;
    if (userId == null) return;
    final requestId = ++_requestId;
    if (tickets.isEmpty) _set(ViewStatus.loading);
    try {
      final fresh = await _service.fetchWallet();
      if (requestId != _requestId) return;
      final at = _clock();
      await _store.save(userId, WalletSnapshot(tickets: fresh, savedAt: at));
      tickets = _usable(fresh);
      savedAt = at;
      offline = false;
      errorMessage = null;
      _set(tickets.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      if (e.isNetworkError && savedAt != null) {
        offline = true;
        _set(tickets.isEmpty ? ViewStatus.empty : ViewStatus.ready);
        return;
      }
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  /// A saved copy can be days old: drop the tickets whose movie already ended.
  List<DigitalTicket> _usable(List<DigitalTicket> all) {
    final at = _clock();
    return all.where((t) => t.phase(at) != TicketPhase.expired).toList();
  }

  void _set(ViewStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
