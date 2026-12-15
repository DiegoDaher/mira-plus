import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the API access token.
///
/// With «Recordarme» ([write] with `persist: true`) the token goes to the
/// platform's secure storage and survives restarts. Without it, the token
/// lives only in memory: closing the app ends the session.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'mira_plus_access_token';
  final FlutterSecureStorage _storage;
  String? _memory;

  Future<String?> read() async => _memory ?? await _storage.read(key: _key);

  Future<void> write(String token, {bool persist = true}) async {
    _memory = token;
    if (persist) {
      await _storage.write(key: _key, value: token);
    } else {
      await _storage.delete(key: _key);
    }
  }

  Future<void> clear() async {
    _memory = null;
    await _storage.delete(key: _key);
  }
}
