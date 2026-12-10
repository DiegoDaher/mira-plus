import 'package:material_ui/material_ui.dart';

import '../utils/view_status.dart';
import 'brand_loader.dart';

/// Renders the loading / empty / error states consistently.
/// [builder] is only called when [status] is [ViewStatus.ready].
class AsyncView extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.status,
    required this.builder,
    this.errorMessage,
    this.emptyMessage = 'No hay nada por aquí todavía.',
    this.onRetry,
    this.emptyAction,
  });

  final ViewStatus status;
  final WidgetBuilder builder;
  final String? errorMessage;
  final String emptyMessage;
  final VoidCallback? onRetry;

  /// Optional button under the empty message (e.g. "Ir a la cartelera").
  final Widget? emptyAction;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case ViewStatus.initial:
      case ViewStatus.loading:
        return const _Centered(
          key: ValueKey('async-loading'),
          child: BrandLoader(size: 56),
        );
      case ViewStatus.empty:
        return _Message(
          key: const ValueKey('async-empty'),
          icon: Icons.movie_filter_outlined,
          message: emptyMessage,
          action: emptyAction,
        );
      case ViewStatus.error:
        return _Message(
          key: const ValueKey('async-error'),
          icon: Icons.cloud_off_outlined,
          message: errorMessage ?? 'Algo salió mal.',
          action: onRetry == null
              ? null
              : FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reintentar'),
                ),
        );
      case ViewStatus.ready:
        return builder(context);
    }
  }
}

class _Centered extends StatelessWidget {
  const _Centered({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 64), child: Center(child: child));
  }
}

class _Message extends StatelessWidget {
  const _Message({super.key, required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Centered(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}
