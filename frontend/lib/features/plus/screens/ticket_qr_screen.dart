import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../models/digital_ticket.dart';
import '../services/brightness_booster.dart';
import '../view_models/ticket_qr_view_model.dart';
import '../widgets/offline_banner.dart';
import '../widgets/ticket_phase_chip.dart';
import '../widgets/ticket_qr_code.dart';

/// PLUS · one ticket at full size (/plus/boleto/:id): the QR the door scans.
/// The screen brightness goes up while it is open and comes back when leaving.
class TicketQrScreen extends StatefulWidget {
  const TicketQrScreen({super.key, this.backPath = '/plus', this.backLabel = 'Mis boletos'});

  final String backPath;
  final String backLabel;

  @override
  State<TicketQrScreen> createState() => _TicketQrScreenState();
}

class _TicketQrScreenState extends State<TicketQrScreen> {
  late final BrightnessBooster _brightness = context.read<BrightnessBooster>();

  @override
  void initState() {
    super.initState();
    _brightness.boost();
  }

  @override
  void dispose() {
    _brightness.restore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TicketQrViewModel>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(widget.backPath),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(widget.backLabel),
          ),
          const SizedBox(height: 12),
          AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
            builder: (context) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _QrTicket(vm: vm, ticket: vm.ticket!),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrTicket extends StatelessWidget {
  const _QrTicket({required this.vm, required this.ticket});

  final TicketQrViewModel vm;
  final DigitalTicket ticket;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = vm.now();
    final r = ticket.reservation;
    final s = r.showtime;
    final width = MediaQuery.sizeOf(context).width;
    final qrSize = (width - 120).clamp(180.0, 300.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vm.offline) ...[const OfflineBanner(savedAt: null), const SizedBox(height: 14)],
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            children: [
              const MonoLabel('Boleto digital · Mira+'),
              const SizedBox(height: 8),
              Text(
                s.movie.title,
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '${DateFormatEs.weekdayDay(s.startsAt)} · ${DateFormatEs.time(s.startsAt)}',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 18),
              TicketQrCode(ticket: ticket, phase: ticket.phase(now), size: qrSize),
              const SizedBox(height: 14),
              SelectableText(
                r.code,
                key: const Key('qr-ticket-code'),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 24,
                  letterSpacing: 4,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Si el lector falla, dicta este código en la entrada.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              TicketPhaseChip(ticket: ticket, now: now),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 24,
                runSpacing: 10,
                children: [
                  _Info('Cine', s.cinema.name),
                  _Info('Sala', '${s.room.name} · ${s.room.format.label}'),
                  _Info('Asientos', r.seats.join(', ')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'El QR está firmado por Mira+: no sirve una captura editada y solo entra una vez.',
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MonoLabel(label),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
