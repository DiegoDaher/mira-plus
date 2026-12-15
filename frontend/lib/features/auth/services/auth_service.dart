import '../../../core/api/api_client.dart';
import '../../../core/api/token_storage.dart';
import '../models/auth_user.dart';

/// Talks to /auth/* and keeps the access token in [TokenStorage].
class AuthService {
  AuthService(this._api, this._tokens);

  final ApiClient _api;
  final TokenStorage _tokens;

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _api.post('/auth/register', body: {
      'fullName': fullName,
      'email': email,
      'password': password,
      'passwordConfirmation': passwordConfirmation,
    }) as Map<String, dynamic>;
    return _storeSession(json);
  }

  /// [remember] = «Recordarme»: token de 30 días guardado en el dispositivo;
  /// sin él, token de 1 día que solo vive en memoria.
  Future<LoginResult> login({
    required String email,
    required String password,
    bool remember = true,
  }) async {
    final json = await _api.post('/auth/login', body: {
      'email': email,
      'password': password,
      'remember': remember,
    }) as Map<String, dynamic>;
    final user = await _storeSession(json, persist: remember);
    final data = json['data'] as Map<String, dynamic>;
    return LoginResult(user: user, previousLoginAt: AuthUser.parseLocal(data['previousLoginAt']));
  }

  /// Returns the user behind the stored token, or null when there is no token.
  Future<AuthUser?> currentUser() async {
    final token = await _tokens.read();
    if (token == null || token.isEmpty) return null;
    final json = await _api.get('/auth/me') as Map<String, dynamic>;
    return AuthUser.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Revokes the token on the server; the local copy is removed even if that fails.
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      await _tokens.clear();
    }
  }

  Future<void> clearToken() => _tokens.clear();

  Future<AuthUser> _storeSession(Map<String, dynamic> json, {bool persist = true}) async {
    final data = json['data'] as Map<String, dynamic>;
    final token = data['token'] as Map<String, dynamic>;
    await _tokens.write(token['value'] as String, persist: persist);
    return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
  }
}
