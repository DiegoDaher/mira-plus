import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/cinema_event.dart';

/// Small pill with the event type ("MARATÓN").
class EventTypeBadge extends StatelessWidget {
  const EventTypeBadge(this.type, {super.key});

  final EventType type;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = type == EventType.premiere ? theme.colorScheme.secondary : theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(type.icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(type.label.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// Icon + text line used for date, place and price.
class EventMeta extends StatelessWidget {
  const EventMeta({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: theme.colorScheme.secondary),
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
