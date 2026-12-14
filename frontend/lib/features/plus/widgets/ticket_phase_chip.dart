import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../models/digital_ticket.dart';

/// «Acceso abierto hasta las 21:10», colored by where the ticket stands.
class TicketPhaseChip extends StatelessWidget {
  const TicketPhaseChip({super.key, required this.ticket, required this.now});

  final DigitalTicket ticket;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = ticket.phase(now);
    final (icon, color) = switch (phase) {
      TicketPhase.open => (Icons.door_front_door_outlined, AppColors.success),
      TicketPhase.notYet => (Icons.schedule, theme.colorScheme.secondary),
      TicketPhase.used => (Icons.verified_outlined, theme.colorScheme.onSurfaceVariant),
      TicketPhase.expired => (Icons.history_toggle_off, theme.colorScheme.error),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              ticket.phaseLabel(now),
              style: theme.textTheme.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
