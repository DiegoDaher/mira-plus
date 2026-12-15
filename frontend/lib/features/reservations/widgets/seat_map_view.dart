import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../showtimes/models/showtime.dart';
import '../models/reservation.dart';

const _seatSize = 32.0;
const _gap = 6.0;
const _aisle = 18.0;
const _rowLabelWidth = 22.0;

/// The room seen from the seats: a curved screen on top, rows A–H labelled on
/// both sides and an aisle in the middle. Wider than the space → scrolls sideways.
class SeatMapView extends StatelessWidget {
  const SeatMapView({
    super.key,
    required this.map,
    required this.isSelected,
    required this.onToggle,
  });

  final SeatMap map;
  final bool Function(MapSeat seat) isSelected;
  final ValueChanged<MapSeat> onToggle;

  int get _aisleAfter => (map.columns / 2).ceil();

  double get _naturalWidth =>
      2 * (_rowLabelWidth + _gap) + map.columns * (_seatSize + _gap) - _gap + _aisle;

  @override
  Widget build(BuildContext context) {
    final grid = SizedBox(
      width: _naturalWidth,
      child: Column(
        children: [
          const _Screen(),
          const SizedBox(height: 22),
          for (final row in map.rows)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: Row(
                children: [
                  _RowLabel(row),
                  const SizedBox(width: _gap),
                  for (var n = 1; n <= map.columns; n++) ...[
                    if (n == _aisleAfter + 1) const SizedBox(width: _aisle),
                    _cell(row, n),
                    if (n < map.columns) const SizedBox(width: _gap),
                  ],
                  const SizedBox(width: _gap),
                  _RowLabel(row),
                ],
              ),
            ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (_naturalWidth <= constraints.maxWidth) return Center(child: grid);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(padding: const EdgeInsets.only(bottom: 8), child: grid),
        );
      },
    );
  }

  Widget _cell(String row, int number) {
    final seat = map.seatAt(row, number);
    if (seat == null) return const SizedBox(width: _seatSize, height: _seatSize);
    return SeatButton(seat: seat, selected: isSelected(seat), onTap: () => onToggle(seat));
  }
}

/// One seat. State is told by color and by an icon (taken ✕, accessible ♿,
/// VIP ★), so it does not depend on color alone.
class SeatButton extends StatelessWidget {
  const SeatButton({super.key, required this.seat, required this.selected, required this.onTap});

  final MapSeat seat;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vip = seat.type == SeatType.vip;

    final Color fill;
    final Color border;
    final Color fg;
    if (seat.taken) {
      fill = scheme.surface;
      border = scheme.outline;
      fg = scheme.onSurfaceVariant.withValues(alpha: 0.5);
    } else if (selected) {
      fill = scheme.primary;
      border = scheme.primary;
      fg = scheme.onPrimary;
    } else {
      fill = scheme.surfaceContainerHighest;
      border = vip ? scheme.secondary : scheme.outline;
      fg = vip ? scheme.secondary : scheme.onSurfaceVariant;
    }

    final Widget content = seat.taken
        ? Icon(Icons.close, size: 14, color: fg)
        : seat.type == SeatType.accessible
        ? Icon(Icons.accessible, size: 16, color: fg)
        : Text('${seat.number}', style: theme.textTheme.labelSmall?.copyWith(color: fg));

    final state = seat.taken ? 'ocupado' : (selected ? 'seleccionado' : 'disponible');
    return Semantics(
      button: true,
      enabled: !seat.taken,
      selected: selected,
      label:
          'Fila ${seat.row}, asiento ${seat.number}, ${seat.type.label}, $state, '
          '${formatMxn(seat.price)}',
      excludeSemantics: true,
      child: Tooltip(
        message: seat.taken
            ? '${seat.label} · ocupado'
            : '${seat.label} · ${formatMxn(seat.price)}',
        waitDuration: const Duration(milliseconds: 400),
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.sm),
              bottom: Radius.circular(4),
            ),
            side: BorderSide(color: border, width: vip && !seat.taken ? 1.5 : 1),
          ),
          child: InkWell(
            onTap: seat.taken ? null : onTap,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: _seatSize,
              height: _seatSize,
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Color key of the map, with the price of each seat type.
class SeatLegend extends StatelessWidget {
  const SeatLegend({super.key, required this.prices});

  final Map<SeatType, double> prices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String price(SeatType t) => prices[t] == null ? '' : ' · ${formatMxn(prices[t]!)}';
    Widget item(Widget swatch, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 8),
        Text(text, style: theme.textTheme.bodySmall),
      ],
    );
    Widget box({required Color fill, required Color border, Widget? child}) => Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: border),
      ),
      child: child,
    );

    return Wrap(
      spacing: 18,
      runSpacing: 10,
      children: [
        item(
          box(fill: scheme.surfaceContainerHighest, border: scheme.outline),
          'Disponible${price(SeatType.standard)}',
        ),
        item(box(fill: scheme.primary, border: scheme.primary), 'Tu selección'),
        item(
          box(
            fill: scheme.surface,
            border: scheme.outline,
            child: Icon(Icons.close, size: 12, color: scheme.onSurfaceVariant),
          ),
          'Ocupado',
        ),
        item(
          box(fill: scheme.surfaceContainerHighest, border: scheme.secondary),
          'VIP${price(SeatType.vip)}',
        ),
        item(
          box(
            fill: scheme.surfaceContainerHighest,
            border: scheme.outline,
            child: Icon(Icons.accessible, size: 13, color: scheme.onSurfaceVariant),
          ),
          'Accesible',
        ),
      ],
    );
  }
}

class _RowLabel extends StatelessWidget {
  const _RowLabel(this.row);

  final String row;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _rowLabelWidth,
      child: Text(row, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

/// The curved screen line with its label.
class _Screen extends StatelessWidget {
  const _Screen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        CustomPaint(
          size: const Size(double.infinity, 18),
          painter: _ScreenPainter(theme.colorScheme.secondary),
        ),
        const SizedBox(height: 4),
        Text('PANTALLA', style: theme.textTheme.labelSmall),
      ],
    );
  }
}

class _ScreenPainter extends CustomPainter {
  _ScreenPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * 0.08;
    final path = Path()
      ..moveTo(inset, size.height)
      ..quadraticBezierTo(size.width / 2, 0, size.width - inset, size.height);
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ScreenPainter oldDelegate) => oldDelegate.color != color;
}
