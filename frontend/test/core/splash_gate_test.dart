import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/core/widgets/splash_gate.dart';
import 'package:mira_plus/features/auth/models/auth_user.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:provider/provider.dart';

import '../features/auth/session_view_model_test.dart' show FakeAuthService;

/// restore() queda pendiente hasta que el test complete [gate].
class _SlowAuthService extends FakeAuthService {
  final gate = Completer<void>();

  @override
  Future<AuthUser?> currentUser() async {
    await gate.future;
    return null;
  }
}

Widget _app(SessionViewModel session, {Duration min = Duration.zero, Duration? max}) =>
    ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: Text('cartelera')),
        builder: (context, child) => SplashGate(
          minDuration: min,
          maxDuration: max ?? const Duration(seconds: 8),
          holdFirstFrame: false,
          child: child!,
        ),
      ),
    );

/// Deja correr el fundido de salida completo (el ticker arranca en el frame siguiente).
Future<void> _finishExit(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(SplashGate.exit);
  await tester.pump(SplashGate.exit);
}

void main() {
  testWidgets('covers the app while the session restores, then leaves', (tester) async {
    final auth = _SlowAuthService();
    final session = SessionViewModel(auth)..restore();

    await tester.pumpWidget(_app(session));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SplashScreen), findsOneWidget);

    auth.gate.complete();
    await _finishExit(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('cartelera'), findsOneWidget);
  });

  testWidgets('waits for the minimum duration', (tester) async {
    final session = SessionViewModel(FakeAuthService())..restore();

    await tester.pumpWidget(_app(session, min: const Duration(seconds: 1)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    await _finishExit(tester);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('leaves after the safety cap even if restore() hangs', (tester) async {
    final auth = _SlowAuthService();
    final session = SessionViewModel(auth)..restore();

    await tester.pumpWidget(_app(session, max: const Duration(seconds: 2)));
    await tester.pump(const Duration(seconds: 2));
    await _finishExit(tester);
    expect(find.byType(SplashScreen), findsNothing);

    auth.gate.complete();
  });
}
