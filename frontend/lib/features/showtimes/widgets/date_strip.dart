import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';

/// Horizontal row of day buttons: "HOY 9 DIC", "MAÑANA 10 DIC", "VIE 11 DIC"…
class DateStrip extends StatelessWidget {
  const DateStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelected,
  });

  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _DayButton(
                day: days[i],
                top: switch (i) {
                  0 => 'HOY',
                  1 => 'MAÑANA',
                  _ => DateFormatEs.weekdayShort(days[i]),
                },
                selected: days[i] == selected,
                onTap: () => onSelected(days[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.top,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;
  final String top;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    final muted = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    final month = DateFormatEs.short(day).split(' ').last;
    return Semantics(
      button: true,
      selected: selected,
      label: DateFormatEs.weekdayDay(day),
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primary : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: selected ? scheme.primary : scheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Text(top, style: theme.textTheme.labelSmall?.copyWith(color: muted)),
                  const SizedBox(height: 2),
                  Text('${day.day}', style: theme.textTheme.titleLarge?.copyWith(color: fg)),
                  Text(month, style: theme.textTheme.labelSmall?.copyWith(color: muted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
