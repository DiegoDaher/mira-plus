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
  bool? lastRemember;
  DateTime? previousLoginAt;
  int loginCalls = 0;

  @override
  Future<AuthUser?> currentUser() async {
    if (failWith != null) throw failWith!;
    return stored;
  }

  @override
  Future<LoginResult> login({
    required String email,
    required String password,
    bool remember = true,
  }) async {
    loginCalls++;
    lastRemember = remember;
    if (failWith != null) throw failWith!;
    return LoginResult(user: stored = _user, previousLoginAt: previousLoginAt);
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

  test('login sends "remember" and keeps the previous access', () async {
    final previous = DateTime(2026, 12, 1, 20, 30);
    service.previousLoginAt = previous;
    await vm.login(email: 'a@b.c', password: 'x', remember: false);
    expect(service.lastRemember, isFalse);
    expect(vm.previousLoginAt, previous);

    await vm.login(email: 'a@b.c', password: 'x');
    expect(service.lastRemember, isTrue, reason: 'Recordarme está activo por defecto');
  });

  test('successDelay shows "succeeded" before authenticating', () async {
    final states = <(bool, SessionState)>[];
    vm.addListener(() => states.add((vm.succeeded, vm.state)));
    final ok = await vm.login(
      email: 'a@b.c',
      password: 'x',
      successDelay: const Duration(milliseconds: 5),
    );
    expect(ok, isTrue);
    expect(states, contains((true, SessionState.unknown)),
        reason: 'success phase happens while the router still sees no session');
    expect(states.last, (false, SessionState.authenticated));
  });

  test('logout and resetForm forget the previous access', () async {
    service.previousLoginAt = DateTime(2026, 12, 1);
    await vm.login(email: 'a@b.c', password: 'x');
    vm.resetForm();
    expect(vm.previousLoginAt, isNull);

    await vm.login(email: 'a@b.c', password: 'x');
    await vm.logout();
    expect(vm.previousLoginAt, isNull);
  });

  test('AuthUser parses lastLoginAt to local time', () {
    final user = AuthUser.fromJson({
      'id': 1,
      'email': 'a@b.c',
      'role': 'user',
      'lastLoginAt': '2026-12-09T18:00:00.000+00:00',
    });
    expect(user.lastLoginAt, DateTime.utc(2026, 12, 9, 18).toLocal());
    expect(AuthUser.fromJson({'id': 1, 'email': 'a@b.c'}).lastLoginAt, isNull);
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
      expect(sessionRedirect(SessionState.guest, Uri.parse('/perfil')), '/login?from=%2Fperfil');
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
