import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/token_storage.dart';
import 'package:mira_plus/core/router/app_router.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/features/auth/screens/login_screen.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/auth/widgets/auth_card.dart';
import 'package:mira_plus/features/auth/widgets/brand_submit_button.dart';
import 'package:provider/provider.dart';

import 'session_view_model_test.dart' show FakeAuthService;

/// In-memory stand-in for the platform's secure storage.
class MemorySecureStorage extends Fake implements FlutterSecureStorage {
  final values = <String, String>{};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    switch (invocation.memberName) {
      case #read:
        return Future<String?>.value(values[key]);
      case #write:
        values[key] = invocation.namedArguments[#value] as String;
        return Future<void>.value();
      case #delete:
        values.remove(key);
        return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  late FakeAuthService service;
  late SessionViewModel session;

  setUp(() {
    service = FakeAuthService();
    session = SessionViewModel(service)..state = SessionState.guest;
  });

  Future<void> pumpLogin(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Same guard as the app: once authenticated, /login redirects away.
    final router = GoRouter(
      initialLocation: '/login',
      refreshListenable: session,
      redirect: (_, state) => sessionRedirect(session.state, state.uri),
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: LoginScreen()),
        ),
        GoRoute(
          path: '/perfil',
          builder: (_, _) => const Scaffold(body: Text('PERFIL')),
        ),
        GoRoute(
          path: '/registro',
          builder: (_, _) => const Scaffold(body: Text('REGISTRO')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MediaQuery(
          data: MediaQueryData(size: const Size(1280, 900), disableAnimations: reduceMotion),
          child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
        ),
      ),
    );
    await tester.pump();
  }

  BrandSubmitButton submit(WidgetTester tester) =>
      tester.widget(find.byKey(const ValueKey('auth-submit')));

  final email = find.byKey(const ValueKey('login-email'));
  final password = find.byKey(const ValueKey('login-password'));

  testWidgets('the button turns "ready" only when the form is complete', (tester) async {
    await pumpLogin(tester);
    expect(submit(tester).ready, isFalse);

    await tester.enterText(email, 'ana@mira.test');
    await tester.pump();
    expect(submit(tester).ready, isFalse);

    await tester.enterText(password, 'secreta');
    await tester.pump();
    expect(submit(tester).ready, isTrue);
  });

  testWidgets('an invalid email is flagged after leaving the field', (tester) async {
    await pumpLogin(tester);
    await tester.enterText(email, 'ana@');
    await tester.pump();
    expect(find.text('Correo no válido'), findsNothing, reason: 'no errors while typing');

    await tester.tap(password); // blur the email field
    await tester.pumpAndSettle();
    expect(find.text('Correo no válido'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);

    await tester.enterText(email, 'ana@mira.test');
    await tester.pumpAndSettle();
    expect(find.text('Correo no válido'), findsNothing);
  });

  testWidgets('a valid email shows the success check once blurred', (tester) async {
    await pumpLogin(tester);
    await tester.enterText(email, 'ana@mira.test');
    await tester.tap(password);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('submitting an empty form shows every error and does not call the API', (
    tester,
  ) async {
    await pumpLogin(tester);
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu correo'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
    expect(service.loginCalls, 0);
  });

  testWidgets('a 401 shows the banner and stays on the login', (tester) async {
    service.failWith = const ApiException('Credenciales inválidas', statusCode: 401);
    await pumpLogin(tester);
    await tester.enterText(email, 'ana@mira.test');
    await tester.enterText(password, 'mala');
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Credenciales inválidas'), findsOneWidget);
    expect(find.text('PERFIL'), findsNothing);
  });

  testWidgets('"Recordarme" is sent and success greets with the last access', (tester) async {
    service.previousLoginAt = DateTime(2026, 12, 1, 20, 30);
    await pumpLogin(tester);
    await tester.tap(find.byKey(const ValueKey('login-remember')));
    await tester.pump();
    expect(find.textContaining('solo esta sesión', findRichText: true), findsOneWidget);

    await tester.enterText(email, 'ana@mira.test');
    await tester.enterText(password, 'secreta');
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pump();
    expect(submit(tester).success, isTrue);

    await tester.pumpAndSettle();
    expect(service.lastRemember, isFalse);
    expect(find.text('PERFIL'), findsOneWidget);
    expect(find.textContaining('Último acceso: 1 de diciembre de 2026'), findsOneWidget);
  });

  testWidgets('works with "reduce motion"', (tester) async {
    await pumpLogin(tester, reduceMotion: true);
    await tester.enterText(email, 'ana@mira.test');
    await tester.enterText(password, 'secreta');
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('PERFIL'), findsOneWidget);
  });

  group('passwordStrength', () {
    test('scores length, case, digits and symbols', () {
      expect(AuthValidators.passwordStrength(''), PasswordStrength.empty);
      expect(AuthValidators.passwordStrength('Ab1!'), PasswordStrength.weak);
      expect(AuthValidators.passwordStrength('abcdefgh'), PasswordStrength.weak);
      expect(AuthValidators.passwordStrength('abcdefgh1'), PasswordStrength.fair);
      expect(AuthValidators.passwordStrength('Abcdefgh1'), PasswordStrength.good);
      expect(AuthValidators.passwordStrength('Secreta123!'), PasswordStrength.strong);
    });
  });

  group('TokenStorage', () {
    test('"Recordarme" persists the token', () async {
      final secure = MemorySecureStorage();
      await TokenStorage(secure).write('abc');
      expect(secure.values.values, ['abc']);
      expect(await TokenStorage(secure).read(), 'abc', reason: 'survives a restart');
    });

    test('without "Recordarme" the token only lives in memory', () async {
      final secure = MemorySecureStorage()..values['mira_plus_access_token'] = 'old';
      final tokens = TokenStorage(secure);
      await tokens.write('abc', persist: false);
      expect(await tokens.read(), 'abc');
      expect(secure.values, isEmpty);
      expect(await TokenStorage(secure).read(), isNull, reason: 'gone after a restart');

      await tokens.clear();
      expect(await tokens.read(), isNull);
    });
  });
}
