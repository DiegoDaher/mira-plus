import 'package:material_ui/material_ui.dart';

import '../router/app_modules.dart';
import '../theme/app_theme.dart';
import 'mono_label.dart';

/// Placeholder for modules that are scheduled for later weeks.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(module.icon, size: 32, color: theme.colorScheme.secondary),
              const SizedBox(height: 16),
              MonoLabel('Módulo · semana ${module.week}'),
              const SizedBox(height: 8),
              Text(module.label, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(module.description, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 18),
              Text(
                'En construcción: este módulo se conectará a la API en la semana ${module.week}.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
