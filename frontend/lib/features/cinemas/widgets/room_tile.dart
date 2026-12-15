import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/cinema.dart';
import 'format_badge.dart';

/// Compact card of a room with its capacity by seat type.
class RoomTile extends StatelessWidget {
  const RoomTile({super.key, required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [
      if (room.seatsCount != null) '${room.seatsCount} lugares',
      if ((room.vipSeats ?? 0) > 0) '${room.vipSeats} VIP',
      if ((room.accessibleSeats ?? 0) > 0) '${room.accessibleSeats} accesibles',
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(room.name, style: theme.textTheme.titleSmall)),
              FormatBadge(room.format),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(details.join(' · '), style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
