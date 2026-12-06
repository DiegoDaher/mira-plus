import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/router/app_router.dart';
import 'package:mira_plus/features/auth/models/auth_user.dart';
import 'package:mira_plus/features/auth/services/auth_service.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';

const _user = AuthUser(id: 1, email: 'ana@mira.test', role: 'user', fullName: 'Ana');

class FakeAuthService implements AuthService {
  AuthUser? stored;
  ApiException? failWith;
  bool cleared = false;
  bool loggedOut = false;

  @override
  Future<AuthUser?> currentUser() async {
    if (failWith != null) throw failWith!;
    return stored;
  }

  @override
  Future<AuthUser> login({required String email, required String password}) async {
    if (failWith != null) throw failWith!;
    return stored = _user;
  }

  @override
  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (failWith != null) throw failWith!;
    return stored = _user;
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
    stored = null;
  }

  @override
  Future<void> clearToken() async => cleared = true;
}

void main() {
  late FakeAuthService service;
  late SessionViewModel vm;

  setUp(() {
    service = FakeAuthService();
    vm = SessionViewModel(service);
  });

  test('restore without token ends as guest', () async {
    await vm.restore();
    expect(vm.state, SessionState.guest);
    expect(vm.user, isNull);
  });

  test('restore with a valid token ends authenticated', () async {
    service.stored = _user;
    await vm.restore();
    expect(vm.state, SessionState.authenticated);
    expect(vm.user?.displayName, 'Ana');
  });

  test('restore with an expired token clears it', () async {
    service.failWith = const ApiException('No autenticado', statusCode: 401);
    await vm.restore();
    expect(vm.state, SessionState.guest);
    expect(service.cleared, isTrue);
  });

  test('login success authenticates', () async {
    final ok = await vm.login(email: ' ana@mira.test ', password: 'x');
    expect(ok, isTrue);
    expect(vm.isAuthenticated, isTrue);
    expect(vm.submitting, isFalse);
  });

  test('login failure exposes message and field errors', () async {
    service.failWith = const ApiException(
      'Los datos enviados no son válidos',
      statusCode: 422,
      errors: [FieldError(field: 'email', message: 'Correo inválido')],
    );
    final ok = await vm.login(email: 'x', password: 'y');
    expect(ok, isFalse);
    expect(vm.isAuthenticated, isFalse);
    expect(vm.fieldErrors['email'], 'Correo inválido');
  });

  test('logout returns to guest', () async {
    await vm.login(email: 'a@b.c', password: 'x');
    await vm.logout();
    expect(service.loggedOut, isTrue);
    expect(vm.state, SessionState.guest);
    expect(vm.user, isNull);
  });

  group('sessionRedirect', () {
    test('guests are sent to login from protected routes', () {
      expect(
        sessionRedirect(SessionState.guest, Uri.parse('/perfil')),
        '/login?from=%2Fperfil',
      );
    });

    test('public routes stay open for guests', () {
      expect(sessionRedirect(SessionState.guest, Uri.parse('/cartelera/3')), isNull);
    });

    test('nothing happens while the session is being restored', () {
      expect(sessionRedirect(SessionState.unknown, Uri.parse('/perfil')), isNull);
    });

    test('logged-in users skip login and go back to "from"', () {
      expect(sessionRedirect(SessionState.authenticated, Uri.parse('/login')), '/perfil');
      expect(
        sessionRedirect(SessionState.authenticated, Uri.parse('/login?from=%2Ffavoritos')),
        '/favoritos',
      );
    });
  });
}
