import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// Sacude a [child] en horizontal cada vez que [trigger] cambia.
/// Sin efecto con «reducir movimiento».
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child, this.distance = 6});

  final int trigger;
  final double distance;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.slow);

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final t = _controller.value;
      final dx = math.sin(t * math.pi * 4) * widget.distance * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}
