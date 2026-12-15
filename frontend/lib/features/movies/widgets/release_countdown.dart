import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Time left split into units. Negative durations count as zero.
class CountdownParts {
  const CountdownParts(this.days, this.hours, this.minutes, this.seconds);

  factory CountdownParts.of(Duration remaining) {
    final total = remaining.isNegative ? 0 : remaining.inSeconds;
    return CountdownParts(
      total ~/ 86400,
      (total % 86400) ~/ 3600,
      (total % 3600) ~/ 60,
      total % 60,
    );
  }

  final int days;
  final int hours;
  final int minutes;
  final int seconds;

  bool get isOver => days == 0 && hours == 0 && minutes == 0 && seconds == 0;

  static String pad(int value) => value.toString().padLeft(2, '0');
}

/// Live countdown to [target], ticking every second.
class ReleaseCountdown extends StatefulWidget {
  const ReleaseCountdown({super.key, required this.target, this.compact = false, this.clock});

  final DateTime target;

  /// Compact = one line ("12d 04:31:09"), for cards.
  final bool compact;

  /// Injectable for tests.
  final DateTime Function()? clock;

  @override
  State<ReleaseCountdown> createState() => _ReleaseCountdownState();
}

class _ReleaseCountdownState extends State<ReleaseCountdown> {
  Timer? _timer;
  late CountdownParts _parts;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _tick();
    if (!_parts.isOver) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(_tick));
    }
  }

  @override
  void didUpdateWidget(covariant ReleaseCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _tick();
  }

  void _tick() {
    _parts = CountdownParts.of(widget.target.difference(_now()));
    if (_parts.isOver) _timer?.cancel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = _parts;
    if (p.isOver) {
      return Text('¡Ya en cines!',
          style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.tertiary));
    }

    if (widget.compact) {
      return Semantics(
        label: 'Faltan ${p.days} días, ${p.hours} horas y ${p.minutes} minutos',
        child: ExcludeSemantics(
          child: Text(
            '${p.days}d ${CountdownParts.pad(p.hours)}:${CountdownParts.pad(p.minutes)}:'
            '${CountdownParts.pad(p.seconds)}',
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.secondary),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Faltan ${p.days} días, ${p.hours} horas y ${p.minutes} minutos para el estreno',
      child: ExcludeSemantics(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Unit(value: '${p.days}', label: p.days == 1 ? 'día' : 'días'),
            _Unit(value: CountdownParts.pad(p.hours), label: 'horas'),
            _Unit(value: CountdownParts.pad(p.minutes), label: 'min'),
            _Unit(value: CountdownParts.pad(p.seconds), label: 'seg'),
          ],
        ),
      ),
    );
  }
}

class _Unit extends StatelessWidget {
  const _Unit({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 68,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: 'JetBrainsMono',
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(label.toUpperCase(), style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
