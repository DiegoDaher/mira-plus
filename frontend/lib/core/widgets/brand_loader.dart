import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Loader de marca: el logo M+ con un halo de luz (estela tipo cometa)
/// girando a su alrededor en el degradado primario → acento.
///
/// Con «reducir movimiento» el halo queda estático y completo.
class BrandLoader extends StatefulWidget {
  const BrandLoader({super.key, this.size = 64, this.showLogo = true});

  /// Diámetro total del halo.
  final double size;

  /// Sin logo queda solo el halo (útil en espacios muy pequeños).
  final bool showLogo;

  /// Versión ligera del logo (360 px): carga al instante en el primer frame.
  static const logoAsset = 'assets/brand/mira-plus-logo-sm.png';

  /// Una vuelta completa del halo.
  static const spin = Duration(milliseconds: 1400);

  /// Medio ciclo de la «respiración» del logo.
  static const breathe = Duration(milliseconds: 1600);

  @override
  State<BrandLoader> createState() => _BrandLoaderState();
}

class _BrandLoaderState extends State<BrandLoader> with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: BrandLoader.spin);
  late final AnimationController _breathe =
      AnimationController(vsync: this, duration: BrandLoader.breathe);
  late final Animation<double> _scale = Tween<double>(begin: 0.95, end: 1.0)
      .animate(CurvedAnimation(parent: _breathe, curve: Curves.easeInOut));

  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = AppMotion.reduced(context);
    if (_reduced) {
      _spin.stop();
      _breathe.value = 1;
      _breathe.stop();
    } else {
      if (!_spin.isAnimating) _spin.repeat();
      if (!_breathe.isAnimating) _breathe.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _breathe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      label: 'Cargando',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Resplandor de fondo, muy suave.
            Container(
              width: size * 0.7,
              height: size * 0.7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withValues(alpha: 0.28),
                  AppColors.primary.withValues(alpha: 0),
                ]),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                size: Size.square(size),
                painter: _HaloPainter(progress: _spin, full: _reduced),
              ),
            ),
            if (widget.showLogo)
              ScaleTransition(
                scale: _scale,
                child: Image.asset(
                  BrandLoader.logoAsset,
                  width: size * 0.52,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  // Entra con fundido cuando termina de decodificarse.
                  frameBuilder: (context, child, frame, sync) => sync
                      ? child
                      : AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: AppMotion.of(context, AppMotion.base),
                          child: child,
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pinta el anillo base, la estela con degradado y la «cabeza» de luz.
class _HaloPainter extends CustomPainter {
  _HaloPainter({required this.progress, required this.full}) : super(repaint: progress);

  final Animation<double> progress;

  /// Movimiento reducido: anillo completo y estático.
  final bool full;

  static const _sweep = math.pi * 1.5; // 270° de estela

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = math.max(2.0, size.width * 0.045);
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - stroke * 1.6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Anillo base.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 0.6
        ..color = AppColors.border.withValues(alpha: 0.6),
    );

    if (full) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..shader = const SweepGradient(
          colors: [AppColors.primary, AppColors.accent, AppColors.primary],
        ).createShader(rect);
      canvas.drawCircle(center, radius, paint);
      return;
    }

    final angle = progress.value * 2 * math.pi;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);

    // La estela va de cola transparente (0°) a cabeza brillante (270°). El
    // degradado cubre la vuelta entera y es transparente fuera del arco, para
    // que las puntas redondeadas no se tiñan de acento al salirse del rango.
    final shader = SweepGradient(
      colors: [
        AppColors.primary.withValues(alpha: 0),
        AppColors.primary.withValues(alpha: 0.7),
        AppColors.accent,
        AppColors.accent.withValues(alpha: 0),
        AppColors.primary.withValues(alpha: 0),
      ],
      stops: const [0, 0.45, 0.75, 0.8, 1],
    ).createShader(rect);

    // Pasada difusa: el brillo de la luz.
    canvas.drawArc(
      rect,
      0,
      _sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 2.2
        ..strokeCap = StrokeCap.round
        ..shader = shader
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.4),
    );

    // Pasada nítida.
    canvas.drawArc(
      rect,
      0,
      _sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = shader,
    );

    // Cabeza del cometa.
    final head = center + Offset(math.cos(_sweep), math.sin(_sweep)) * radius;
    canvas.drawCircle(
      head,
      stroke * 1.6,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.5),
    );
    canvas.drawCircle(head, stroke * 0.7, Paint()..color = AppColors.text1);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.full != full || old.progress != progress;
}
