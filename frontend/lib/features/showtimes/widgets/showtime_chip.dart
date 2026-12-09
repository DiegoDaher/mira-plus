import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../models/showtime.dart';

/// One showtime: big time, room / format / audio and how many seats are left.
/// Disabled when it is sold out.
class ShowtimeChip extends StatelessWidget {
  const ShowtimeChip({super.key, required this.showtime, required this.onTap});

  final Showtime showtime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = showtime;
    final seatsText = s.soldOut
        ? 'Agotada'
        : s.almostFull
        ? 'Quedan ${s.seatsAvailable}'
        : '${s.seatsAvailable ?? '—'} lugares';
    final seatsColor = s.soldOut
        ? scheme.error
        : s.almostFull
        ? scheme.secondary
        : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      enabled: !s.soldOut,
      label:
          'Función ${DateFormatEs.time(s.startsAt)}, ${s.room.name}, ${s.room.format.label}, '
          '${s.language.label}, $seatsText, ${s.priceLabel}',
      excludeSemantics: true,
      child: Opacity(
        opacity: s.soldOut ? 0.5 : 1,
        child: Material(
          color: scheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: scheme.outline),
          ),
          child: InkWell(
            onTap: s.soldOut ? null : onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              width: 180,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(DateFormatEs.time(s.startsAt), style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${s.room.name} · ${s.room.format.label} · ${s.language.short}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            seatsText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: seatsColor),
                          ),
                        ),
                        Text(s.priceLabel, style: theme.textTheme.labelMedium),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
