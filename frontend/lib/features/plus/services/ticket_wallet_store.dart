import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/digital_ticket.dart';

/// The tickets saved on the device and when they were synced.
class WalletSnapshot {
  const WalletSnapshot({required this.tickets, required this.savedAt});

  final List<DigitalTicket> tickets;
  final DateTime savedAt;
}

/// PLUS · keeps the user's tickets on the device so the QR opens without connection
/// (at the cinema door the signal is often bad). One entry per account.
abstract class TicketWalletStore {
  Future<WalletSnapshot?> load(int userId);
  Future<void> save(int userId, WalletSnapshot snapshot);
  Future<void> clear(int userId);
}

/// [TicketWalletStore] on `shared_preferences`. The QR is not secret by itself (the door
/// asks the API), but it is personal: it is removed when the session closes.
class PrefsTicketWalletStore implements TicketWalletStore {
  static String _key(int userId) => 'mira_plus_wallet_$userId';

  @override
  Future<WalletSnapshot?> load(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(userId));
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return WalletSnapshot(
        savedAt: DateTime.parse(json['savedAt'] as String),
        tickets: (json['tickets'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(DigitalTicket.fromJson)
            .toList(),
      );
    } on Object {
      await prefs.remove(_key(userId)); // an old or broken copy: start over
      return null;
    }
  }

  @override
  Future<void> save(int userId, WalletSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(userId),
      jsonEncode({
        'savedAt': snapshot.savedAt.toIso8601String(),
        'tickets': [for (final t in snapshot.tickets) t.json],
      }),
    );
  }

  @override
  Future<void> clear(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(userId));
  }
}
