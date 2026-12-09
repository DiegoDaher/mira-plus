import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/cinema.dart';

/// Pill with a room format ("IMAX"). Premium formats use the accent color.
class FormatBadge extends StatelessWidget {
  const FormatBadge(this.format, {super.key});

  final RoomFormat format;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = format == RoomFormat.standard
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(format.label, style: theme.textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}
