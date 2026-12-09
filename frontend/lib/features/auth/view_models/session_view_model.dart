import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';

enum SessionState { unknown, guest, authenticated }

/// App-wide session. The router listens to it to protect private routes.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this._service);

  final AuthService _service;

  SessionState state = SessionState.unknown;
  AuthUser? user;

  /// Login / register form state.
  bool submitting = false;
  String? errorMessage;
  Map<String, String> fieldErrors = const {};

  /// Acceso anterior al login más reciente, para el saludo «Último acceso».
  DateTime? previousLoginAt;

  /// True during the short «success» pause after a valid login/register,
  /// before the session becomes authenticated (and the router leaves /login).
  bool succeeded = false;

  bool get isAuthenticated => state == SessionState.authenticated;

  /// Restores the session from the stored token on app start.
  Future<void> restore() async {
    try {
      user = await _service.currentUser();
    } on ApiException catch (e) {
      user = null;
      if (e.isUnauthorized) await _service.clearToken();
    }
    state = user == null ? SessionState.guest : SessionState.authenticated;
    notifyListeners();
  }

  /// [successDelay]: how long to stay in [succeeded] before authenticating,
  /// so the form can show its success state before the router redirects.
  Future<bool> login({
    required String email,
    required String password,
    bool remember = true,
    Duration successDelay = Duration.zero,
  }) =>
      _submit(successDelay, () async {
        final result =
            await _service.login(email: email.trim(), password: password, remember: remember);
        previousLoginAt = result.previousLoginAt;
        return result.user;
      });

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
    Duration successDelay = Duration.zero,
  }) =>
      _submit(successDelay, () => _service.register(
            fullName: fullName.trim(),
            email: email.trim(),
            password: password,
            passwordConfirmation: passwordConfirmation,
          ));

  Future<void> logout() async {
    try {
      await _service.logout();
    } on ApiException {
      // The token is already gone locally; nothing else to do.
    }
    user = null;
    previousLoginAt = null;
    state = SessionState.guest;
    notifyListeners();
  }

  /// Called after the profile changes (e.g. a new name) to refresh the UI.
  void updateUser(AuthUser value) {
    if (!isAuthenticated) return;
    user = value;
    notifyListeners();
  }

  /// Clears errors when the user switches between login and register.
  void resetForm() {
    errorMessage = null;
    fieldErrors = const {};
    previousLoginAt = null;
    notifyListeners();
  }

  Future<bool> _submit(Duration successDelay, Future<AuthUser> Function() action) async {
    submitting = true;
    previousLoginAt = null;
    errorMessage = null;
    fieldErrors = const {};
    notifyListeners();
    try {
      user = await action();
      if (successDelay > Duration.zero) {
        submitting = false;
        succeeded = true;
        notifyListeners();
        await Future<void>.delayed(successDelay);
      }
      state = SessionState.authenticated;
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      fieldErrors = {
        for (final err in e.errors)
          if (err.field != null) err.field!: err.message,
      };
      return false;
    } finally {
      submitting = false;
      succeeded = false;
      notifyListeners();
    }
  }
}
