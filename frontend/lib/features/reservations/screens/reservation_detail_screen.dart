import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../movies/widgets/movie_image.dart';
import '../models/reservation.dart';
import '../view_models/reservations_view_model.dart';
import '../widgets/ticket_card.dart';

/// The ticket (GET /reservations/:id). Right after booking it opens with [isNew].
class ReservationDetailScreen extends StatelessWidget {
  const ReservationDetailScreen({super.key, this.isNew = false});

  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReservationDetailViewModel>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go('/reservas'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Mis reservas'),
          ),
          const SizedBox(height: 12),
          AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
            builder: (context) => _Ticket(vm: vm, reservation: vm.reservation!, isNew: isNew),
          ),
        ],
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.vm, required this.reservation, required this.isNew});

  final ReservationDetailViewModel vm;
  final Reservation reservation;
  final bool isNew;

  Future<void> _cancel(BuildContext context) async {
    if (!await confirmCancellation(context, reservation)) return;
    final error = await vm.cancel();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Reserva cancelada. Tus asientos quedaron libres.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = reservation;
    final s = r.showtime;

    final info = Wrap(
      spacing: 28,
      runSpacing: 14,
      children: [
        _Info('Fecha', DateFormatEs.weekdayDay(s.startsAt)),
        _Info('Hora', DateFormatEs.time(s.startsAt)),
        _Info('Cine', s.cinema.name),
        _Info('Sala', '${s.room.name} · ${s.room.format.label} · ${s.language.short}'),
        _Info('Asientos', r.seats.join(', ')),
        _Info('Total', '${r.totalLabel} · ${r.ticketsLabel}'),
      ],
    );

    final ticket = Container(
      constraints: const BoxConstraints(maxWidth: 760),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(
                    width: 84,
                    height: 126,
                    child: MovieImage(url: s.movie.posterUrl, title: s.movie.title),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReservationStatusBadge(reservation: r),
                      const SizedBox(height: 10),
                      Text(s.movie.title, style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (s.movie.classification != null)
                            'Clasificación ${s.movie.classification}',
                          if (s.movie.durationMin != null) '${s.movie.durationMin} min',
                        ].join(' · '),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const _Perforation(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MonoLabel('Código de boleto'),
                const SizedBox(height: 6),
                SelectableText(
                  r.code,
                  key: const Key('ticket-code'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 30,
                    letterSpacing: 4,
                    color: r.isCancelled
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  r.isCancelled
                      ? 'Esta reserva fue cancelada y sus asientos se liberaron.'
                      : r.isCheckedIn
                      ? 'Entrada registrada. ¡Disfruta la función!'
                      : 'Muestra tu QR en la entrada de la sala. Es una reserva simulada: no hubo cobro.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                info,
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isNew && !r.isCancelled) ...[
          Row(
            children: [
              Icon(Icons.check_circle, color: theme.colorScheme.tertiary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '¡Listo! Tu reserva está confirmada',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        ticket,
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            // PLUS: the signed QR the door scans.
            if (!r.isCancelled && (r.isUpcoming() || r.isCheckedIn))
              FilledButton.icon(
                key: const Key('show-qr'),
                onPressed: () => context.go('/plus/boleto/${r.id}?from=/reservas/${r.id}'),
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: const Text('Mostrar QR'),
              ),
            OutlinedButton.icon(
              onPressed: () => context.go('/reservas'),
              icon: const Icon(Icons.confirmation_number_outlined, size: 18),
              label: const Text('Ir a mis reservas'),
            ),
            if (r.isUpcoming())
              OutlinedButton.icon(
                onPressed: vm.cancelling ? null : () => _cancel(context),
                icon: vm.cancelling
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.close, size: 18),
                label: const Text('Cancelar reserva'),
              ),
          ],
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
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MonoLabel(label),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}

/// Dashed line with notches, like the tear-off part of a ticket.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget notch(bool left) => Container(
      width: 12,
      height: 24,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.horizontal(
          left: left ? Radius.zero : const Radius.circular(12),
          right: left ? const Radius.circular(12) : Radius.zero,
        ),
      ),
    );
    return Row(
      children: [
        notch(true),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final dashes = (constraints.maxWidth / 12).floor();
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < dashes; i++)
                    Container(width: 6, height: 1.5, color: scheme.outline),
                ],
              );
            },
          ),
        ),
        notch(false),
      ],
    );
  }
}
