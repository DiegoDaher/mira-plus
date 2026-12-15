import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/core/widgets/brand_loader.dart';

Widget _wrap(Widget child, {bool reduced = false}) => MaterialApp(
      theme: AppTheme.dark,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  testWidgets('shows the logo and announces loading', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_wrap(const BrandLoader()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(Image), findsOneWidget);
    expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
    semantics.dispose();
  });

  testWidgets('stays still with reduced motion', (tester) async {
    await tester.pumpWidget(_wrap(const BrandLoader(), reduced: true));
    await tester.pump();

    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('can hide the logo', (tester) async {
    await tester.pumpWidget(_wrap(const BrandLoader(showLogo: false)));
    expect(find.byType(Image), findsNothing);
  });
}
