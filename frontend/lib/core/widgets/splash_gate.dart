import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/view_models/session_view_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'brand_loader.dart';

/// Pantalla de bienvenida del arranque en frío.
///
/// Pinta la app debajo y la tapa con [SplashScreen] hasta que la sesión deja
/// de ser `unknown` (terminó `restore()`) y pasó [minDuration]. Después sale
/// con un fundido y se quita del árbol. [maxDuration] es un tope de seguridad
/// por si `restore()` no responde.
///
/// Con [holdFirstFrame] retiene el primer frame de Flutter hasta tener el logo
/// decodificado: mientras, sigue visible la splash nativa (Android/iOS) o la
/// HTML (web), y el relevo ocurre ya con el logo en su sitio.
class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    this.minDuration = const Duration(milliseconds: 1400),
    this.maxDuration = const Duration(seconds: 8),
    this.holdFirstFrame = true,
  });

  final Widget child;
  final Duration minDuration;
  final Duration maxDuration;
  final bool holdFirstFrame;

  /// Tope para retener el primer frame si el logo no llega.
  static const holdLimit = Duration(seconds: 2);

  /// Duración del fundido de salida.
  static const exit = Duration(milliseconds: 450);

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _exit = AnimationController(vsync: this, duration: SplashGate.exit);
  late final Animation<double> _fade =
      Tween<double>(begin: 1, end: 0).animate(CurvedAnimation(parent: _exit, curve: AppMotion.curve));
  late final Animation<double> _zoom =
      Tween<double>(begin: 1, end: 1.08).animate(CurvedAnimation(parent: _exit, curve: AppMotion.curve));

  Timer? _minTimer;
  Timer? _maxTimer;
  Timer? _holdTimer;
  bool _holding = false;
  bool _precached = false;
  bool _minElapsed = false;
  bool _timedOut = false;
  bool _removed = false;
  late final SessionViewModel _session = context.read<SessionViewModel>();

  @override
  void initState() {
    super.initState();
    _session.addListener(_maybeExit);
    _maxTimer = Timer(widget.maxDuration, () {
      _timedOut = true;
      _maybeExit();
    });
    if (widget.holdFirstFrame) {
      _holding = true;
      WidgetsBinding.instance.deferFirstFrame();
      _holdTimer = Timer(SplashGate.holdLimit, _releaseFirstFrame);
    } else {
      _startMinTimer();
    }
  }

  /// [minDuration] cuenta desde que la splash animada es visible.
  void _startMinTimer() {
    _minElapsed = widget.minDuration == Duration.zero;
    if (_minElapsed) return;
    _minTimer = Timer(widget.minDuration, () {
      _minElapsed = true;
      _maybeExit();
    });
  }

  void _releaseFirstFrame() {
    if (!_holding) return;
    _holding = false;
    _holdTimer?.cancel();
    WidgetsBinding.instance.allowFirstFrame();
    if (mounted) _startMinTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_holding && !_precached) {
      _precached = true;
      precacheImage(const AssetImage(BrandLoader.logoAsset), context)
          .whenComplete(_releaseFirstFrame);
    }
    // Si restore() ya terminó antes del primer frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeExit());
  }

  void _maybeExit() {
    if (!mounted || _removed || _exit.isAnimating || _exit.isCompleted) return;
    final restored = _session.state != SessionState.unknown;
    if (!(_timedOut || (restored && _minElapsed))) return;
    _minTimer?.cancel();
    _maxTimer?.cancel();
    _exit.duration = AppMotion.of(context, SplashGate.exit);
    _session.removeListener(_maybeExit);
    setState(() {}); // IgnorePointer durante la salida.
    _exit.forward().whenComplete(() {
      if (mounted) setState(() => _removed = true);
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    if (_holding) {
      _holding = false;
      WidgetsBinding.instance.allowFirstFrame();
    }
    _session.removeListener(_maybeExit);
    _minTimer?.cancel();
    _maxTimer?.cancel();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_removed) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: widget.child),
        IgnorePointer(
          ignoring: _exit.isAnimating || _exit.isCompleted,
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(scale: _zoom, child: const SplashScreen()),
          ),
        ),
      ],
    );
  }
}

/// Contenido visual de la bienvenida: halo + logo, wordmark y una línea.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = theme.textTheme.headlineMedium?.copyWith(letterSpacing: 2);
    final entry = AppMotion.of(context, AppMotion.slow * 2);

    return Material(
      color: AppColors.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 0.9,
            colors: [
              AppColors.primary.withValues(alpha: 0.16),
              AppColors.background.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandLoader(size: 132),
                const SizedBox(height: 28),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: entry,
                  curve: AppMotion.curve,
                  builder: (context, t, child) => Opacity(
                    opacity: t,
                    child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        label: 'Mira+',
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('MIRA', style: word),
                            const SizedBox(width: 6),
                            Text('+', style: word?.copyWith(color: AppColors.accent)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'PREPARANDO TU FUNCIÓN',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.text2,
                          letterSpacing: 2.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
