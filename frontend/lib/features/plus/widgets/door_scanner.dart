import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_theme.dart';

/// PLUS · the camera of «Validar entrada». Injectable (app.dart) so tests and
/// platforms without a camera can use something else.
abstract class DoorScanner {
  Widget build(BuildContext context, ValueChanged<String> onDetect);
}

/// Reads QR codes with `mobile_scanner` on Android, iOS, macOS and the web.
/// Elsewhere (Windows) it says so: the code can still be typed by hand.
class CameraDoorScanner implements DoorScanner {
  static bool get supported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  Widget build(BuildContext context, ValueChanged<String> onDetect) {
    if (!supported) {
      return const NoCameraMessage('Este dispositivo no tiene lector de cámara.');
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          onDetect: (capture) {
            for (final barcode in capture.barcodes) {
              final value = barcode.rawValue;
              if (value != null && value.isNotEmpty) {
                onDetect(value);
                return;
              }
            }
          },
          errorBuilder: (context, error) => NoCameraMessage(
            error.errorCode == MobileScannerErrorCode.permissionDenied
                ? 'Mira+ no tiene permiso para usar la cámara.'
                : 'No se pudo abrir la cámara.',
          ),
        ),
        const IgnorePointer(child: _Frame()),
      ],
    );
  }
}

/// Square guide over the camera preview.
class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;
    return Center(
      child: FractionallySizedBox(
        widthFactor: 0.7,
        heightFactor: 0.7,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 3),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
        ),
      ),
    );
  }
}

/// Shown instead of the camera, pointing to the manual code.
class NoCameraMessage extends StatelessWidget {
  const NoCameraMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_outlined,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                '$message Escribe el código del boleto abajo.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
