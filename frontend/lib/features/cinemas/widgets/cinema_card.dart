import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../events/widgets/event_type_badge.dart' show EventMeta;
import '../models/cinema.dart';
import 'format_badge.dart';

/// Card of the "Cines" list: name, address, formats and a call to action.
class CinemaCard extends StatelessWidget {
  const CinemaCard({super.key, required this.cinema, required this.onTap});

  final Cinema cinema;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rooms = cinema.roomTotal;
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(Icons.location_city_outlined, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cinema.name, style: theme.textTheme.titleLarge),
                        if (cinema.city != null)
                          Text(cinema.city!, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (cinema.address != null)
                EventMeta(icon: Icons.place_outlined, text: cinema.address!),
              const SizedBox(height: 6),
              EventMeta(
                icon: Icons.meeting_room_outlined,
                text: '$rooms ${rooms == 1 ? 'sala' : 'salas'}',
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final f in cinema.formats) FormatBadge(f)],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onTap,
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const Text('Ver funciones'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
