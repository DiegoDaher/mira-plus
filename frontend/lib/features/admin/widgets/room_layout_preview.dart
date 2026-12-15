import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../reservations/models/reservation.dart';
import '../models/admin_models.dart';

/// Live preview of a room's seat map in the room editor, drawn like the booking map
/// (same seat shape and colors, aisle in the middle, screen on top).
/// Tapping a row letter toggles it VIP; tapping a seat toggles it accessible.
class RoomLayoutPreview extends StatelessWidget {
  const RoomLayoutPreview({super.key, required this.layout, this.onToggleRow, this.onToggleSeat});

  final RoomLayout layout;
  final ValueChanged<String>? onToggleRow;
  final ValueChanged<String>? onToggleSeat;

  static const _seat = 26.0;
  static const _gap = 5.0;
  static const _aisle = 16.0;
  static const _label = 22.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final aisleAfter = (layout.seatsPerRow / 2).ceil();
    final width = 2 * (_label + _gap) + layout.seatsPerRow * (_seat + _gap) - _gap + _aisle;

    Widget rowLabel(String row) {
      final vip = layout.vipRows.contains(row);
      return Tooltip(
        message: vip ? 'Fila $row VIP · toca para quitar' : 'Toca para hacer VIP la fila $row',
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onToggleRow == null ? null : () => onToggleRow!(row),
          child: SizedBox(
            width: _label,
            height: _seat,
            child: Center(
              child: Text(
                row,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: vip ? scheme.secondary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget cell(String row, int number) {
      final type = layout.typeOf(row, number);
      final vip = type == SeatType.vip;
      final fg = vip ? scheme.secondary : scheme.onSurfaceVariant;
      return Semantics(
        button: true,
        label: 'Fila $row, asiento $number, ${type.label}',
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.fast),
          width: _seat,
          height: _seat,
          decoration: BoxDecoration(
            color: type == SeatType.accessible
                ? scheme.tertiary.withValues(alpha: 0.15)
                : scheme.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.sm),
              bottom: Radius.circular(4),
            ),
            border: Border.all(
              color: type == SeatType.accessible
                  ? scheme.tertiary
                  : (vip ? scheme.secondary : scheme.outline),
              width: vip ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            onTap: onToggleSeat == null ? null : () => onToggleSeat!('$row$number'),
            child: Center(
              child: type == SeatType.accessible
                  ? Icon(Icons.accessible, size: 14, color: scheme.tertiary)
                  : Text(
                      '$number',
                      style: theme.textTheme.labelSmall?.copyWith(color: fg, fontSize: 9),
                    ),
            ),
          ),
        ),
      );
    }

    final grid = SizedBox(
      width: width,
      child: Column(
        children: [
          Container(
            height: 6,
            margin: EdgeInsets.symmetric(horizontal: width * 0.08),
            decoration: BoxDecoration(
              gradient: BrandTheme.of(context).gradient,
              borderRadius: BorderRadius.circular(6),
              boxShadow: BrandTheme.glow(scheme.secondary, alpha: 0.35),
            ),
          ),
          const SizedBox(height: 6),
          Text('PANTALLA', style: theme.textTheme.labelSmall),
          const SizedBox(height: 16),
          for (final row in layout.rowLetters)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: Row(
                children: [
                  rowLabel(row),
                  const SizedBox(width: _gap),
                  for (var n = 1; n <= layout.seatsPerRow; n++) ...[
                    if (n == aisleAfter + 1) const SizedBox(width: _aisle),
                    cell(row, n),
                    if (n < layout.seatsPerRow) const SizedBox(width: _gap),
                  ],
                  const SizedBox(width: _gap),
                  rowLabel(row),
                ],
              ),
            ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) => width <= constraints.maxWidth
          ? Center(child: grid)
          : SingleChildScrollView(scrollDirection: Axis.horizontal, child: grid),
    );
  }
}
