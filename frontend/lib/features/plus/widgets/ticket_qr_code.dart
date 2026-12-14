import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../models/digital_ticket.dart';

/// The QR of a ticket on a white card (scanners read dark on light best),
/// with the Mira+ logo in the middle. Error correction H keeps it readable
/// with the logo on top. A spent or expired ticket is dimmed and stamped.
class TicketQrCode extends StatelessWidget {
  const TicketQrCode({super.key, required this.ticket, required this.phase, this.size = 240});

  final DigitalTicket ticket;
  final TicketPhase phase;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stamp = switch (phase) {
      TicketPhase.used => 'USADO',
      TicketPhase.expired => 'VENCIDO',
      _ => null,
    };
    final qr = Container(
      key: const Key('ticket-qr'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: QrImageView(
        data: ticket.qrToken,
        size: size,
        padding: EdgeInsets.zero,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
        semanticsLabel: 'Código QR del boleto ${ticket.reservation.code}',
        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF0B0B10)),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: Color(0xFF0B0B10),
        ),
        embeddedImage: const AssetImage('assets/brand/mira-plus-logo-sm.png'),
        embeddedImageStyle: QrEmbeddedImageStyle(size: Size.square(size * 0.2)),
      ),
    );
    if (stamp == null) return qr;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0.25, child: qr),
        Transform.rotate(
          angle: -0.25,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.error, width: 3),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              stamp,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.error,
                letterSpacing: 6,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
