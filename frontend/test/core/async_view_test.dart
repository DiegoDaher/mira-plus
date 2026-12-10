import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mira_plus/core/theme/app_theme.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/core/widgets/async_view.dart';
import 'package:mira_plus/core/widgets/brand_loader.dart';

Widget _wrap(Widget child) => MaterialApp(theme: AppTheme.dark, home: Scaffold(body: child));

void main() {
  testWidgets('shows loader, empty, error with retry, and content', (tester) async {
    await tester.pumpWidget(_wrap(AsyncView(
      status: ViewStatus.loading,
      builder: (_) => const Text('contenido'),
    )));
    expect(find.byType(BrandLoader), findsOneWidget);

    await tester.pumpWidget(_wrap(AsyncView(
      status: ViewStatus.empty,
      emptyMessage: 'Vacío',
      builder: (_) => const Text('contenido'),
    )));
    expect(find.text('Vacío'), findsOneWidget);

    var retried = false;
    await tester.pumpWidget(_wrap(AsyncView(
      status: ViewStatus.error,
      errorMessage: 'Falló',
      onRetry: () => retried = true,
      builder: (_) => const Text('contenido'),
    )));
    expect(find.text('Falló'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    expect(retried, isTrue);

    await tester.pumpWidget(_wrap(AsyncView(
      status: ViewStatus.ready,
      builder: (_) => const Text('contenido'),
    )));
    expect(find.text('contenido'), findsOneWidget);
  });
}
