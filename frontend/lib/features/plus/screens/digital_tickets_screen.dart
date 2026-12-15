import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../movies/widgets/movie_image.dart';
import '../models/digital_ticket.dart';
import '../view_models/ticket_wallet_view_model.dart';
import '../widgets/offline_banner.dart';
import '../widgets/ticket_phase_chip.dart';

/// PLUS · «Mis boletos digitales» (/plus): the tickets that can still be used,
/// saved on the device so they open without connection.
class DigitalTicketsScreen extends StatefulWidget {
  const DigitalTicketsScreen({super.key, this.showHeader = true});

  /// False when it lives inside another screen that already has a title.
  final bool showHeader;

  @override
  State<DigitalTicketsScreen> createState() => _DigitalTicketsScreenState();
}

class _DigitalTicketsScreenState extends State<DigitalTicketsScreen> {
  @override
  void initState() {
    super.initState();
    // The wallet is app-wide: refresh it so a ticket booked a moment ago shows up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TicketWalletViewModel>().sync();
    });
  }

  @override
  Widget build(BuildContext context) {
    final showHeader = widget.showHeader;
    final vm = context.watch<TicketWalletViewModel>();
    final theme = Theme.of(context);
    final now = vm.now();

    return RefreshIndicator(
      onRefresh: vm.sync,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader) ...[
              const MonoLabel('PLUS · Boleto digital'),
              const SizedBox(height: 6),
              Text('Mis boletos digitales', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                'Muestra el QR en la entrada de la sala. Se guardan en tu dispositivo: '
                'funcionan aunque no tengas señal.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
            ],
            if (vm.offline) ...[
              OfflineBanner(savedAt: vm.savedAt, onRetry: vm.sync),
              const SizedBox(height: 14),
            ],
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              onRetry: vm.sync,
              emptyMessage:
                  'No tienes boletos próximos. Reserva una función y aquí aparecerá su QR.',
              emptyAction: FilledButton.icon(
                onPressed: () => context.go('/cartelera'),
                icon: const Icon(Icons.movie_outlined, size: 18),
                label: const Text('Ver cartelera'),
              ),
              builder: (context) => LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final columns = constraints.maxWidth >= 980 ? 2 : 1;
                  final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final t in vm.tickets)
                        SizedBox(
                          width: width,
                          child: _WalletTile(
                            ticket: t,
                            now: now,
                            onOpen: () => context.go('/plus/boleto/${t.id}'),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  const _WalletTile({required this.ticket, required this.now, required this.onOpen});

  final DigitalTicket ticket;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = ticket.reservation;
    final s = r.showtime;
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('wallet-ticket-${r.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  width: 64,
                  height: 96,
                  child: MovieImage(url: s.movie.posterUrl, title: s.movie.title),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.code, style: theme.textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Text(s.movie.title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${DateFormatEs.weekdayDay(s.startsAt)} · ${DateFormatEs.time(s.startsAt)} · '
                      '${s.cinema.name} · ${s.room.name} · ${r.seats.join(', ')}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    TicketPhaseChip(ticket: ticket, now: now),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.qr_code_2, size: 34, color: theme.colorScheme.secondary),
            ],
          ),
        ),
      ),
    );
  }
}
