import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/view_status.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../events/widgets/event_type_badge.dart' show EventMeta;
import '../models/reservation.dart';
import '../view_models/seat_selection_view_model.dart';
import '../widgets/seat_map_view.dart';

/// Requirement 15: seat map of a showtime and the booking summary.
/// Desktop: map + side panel. Phone: map + bottom bar.
class SeatSelectionScreen extends StatelessWidget {
  const SeatSelectionScreen({super.key});

  static const wideBreakpoint = 900.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SeatSelectionViewModel>();
    final map = vm.map;
    if (vm.status != ViewStatus.ready || map == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: () => context.go('/cines'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Ver cines'),
            ),
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              onRetry: vm.load,
              builder: (_) => const SizedBox(),
            ),
          ],
        ),
      );
    }

    final header = _Header(map: map);
    final mapCard = _MapCard(map: map, vm: vm);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= wideBreakpoint) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: mapCard),
                    const SizedBox(width: 20),
                    SizedBox(width: 320, child: _SummaryPanel(vm: vm)),
                  ],
                ),
              ],
            ),
          );
        }
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [header, const SizedBox(height: 16), mapCard],
                ),
              ),
            ),
            _SummaryBar(vm: vm),
          ],
        );
      },
    );
  }
}

Future<void> _confirm(BuildContext context, SeatSelectionViewModel vm) async {
  final reservation = await vm.confirm();
  if (reservation != null && context.mounted) {
    context.go('/reservas/${reservation.id}?nueva=1');
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.map});

  final SeatMap map;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = map.showtime;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => context.go('/cartelera/${s.movie.id}/funciones'),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Cambiar horario'),
        ),
        const SizedBox(height: 8),
        const MonoLabel('Elige tus asientos'),
        const SizedBox(height: 6),
        Text(s.movie.title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 18,
          runSpacing: 6,
          children: [
            EventMeta(
              icon: Icons.event_outlined,
              text: '${DateFormatEs.weekdayDay(s.startsAt)} · ${DateFormatEs.time(s.startsAt)}',
            ),
            EventMeta(
              icon: Icons.place_outlined,
              text:
                  '${s.cinema.name} · ${s.room.name} · ${s.room.format.label} · ${s.language.label}',
            ),
          ],
        ),
      ],
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.map, required this.vm});

  final SeatMap map;
  final SeatSelectionViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SeatMapView(map: map, isSelected: vm.isSelected, onToggle: vm.toggle),
          const SizedBox(height: 18),
          Divider(color: theme.colorScheme.outline, height: 1),
          const SizedBox(height: 14),
          SeatLegend(prices: map.prices),
          const SizedBox(height: 10),
          Text(
            '${map.availableCount} de ${map.seats.length} lugares disponibles',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Desktop side panel: picked seats, total and the confirm button.
class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.vm});

  final SeatSelectionViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tu reserva', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (vm.notice != null) ...[_Notice(vm: vm), const SizedBox(height: 12)],
          if (vm.selected.isEmpty)
            Text(
              'Toca un asiento del mapa para elegirlo. Puedes llevar hasta '
              '${SeatSelectionViewModel.maxSeats} boletos.',
              style: theme.textTheme.bodyMedium,
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in vm.selected) _SeatPill(seat: s, onRemove: () => vm.toggle(s)),
              ],
            ),
          const SizedBox(height: 18),
          Divider(color: theme.colorScheme.outline, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${vm.selected.length} ${vm.selected.length == 1 ? 'boleto' : 'boletos'}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(vm.totalLabel, style: theme.textTheme.headlineMedium),
            ],
          ),
          const SizedBox(height: 16),
          _ConfirmButton(vm: vm),
          const SizedBox(height: 10),
          Text(
            'Reserva simulada: no se hace ningún cobro.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Phone bottom bar: the same summary, compact.
class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.vm});

  final SeatSelectionViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = vm.selected.map((s) => s.label).join(', ');
    return Material(
      color: theme.colorScheme.surface,
      shape: Border(top: BorderSide(color: theme.colorScheme.outline)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (vm.notice != null) ...[_Notice(vm: vm), const SizedBox(height: 10)],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vm.selected.isEmpty ? 'Elige tus asientos' : labels,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                        Text(
                          vm.selected.isEmpty
                              ? 'Hasta ${SeatSelectionViewModel.maxSeats} boletos'
                              : '${vm.selected.length} ${vm.selected.length == 1 ? 'boleto' : 'boletos'} · ${vm.totalLabel}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _ConfirmButton(vm: vm, compact: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({required this.vm, this.compact = false});

  final SeatSelectionViewModel vm;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: vm.canConfirm ? () => _confirm(context, vm) : null,
      icon: vm.submitting
          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.check, size: 18),
      label: Text(compact ? 'Confirmar' : 'Confirmar reserva'),
    );
  }
}

/// Banner for a 409 (someone took a seat meanwhile) or another failure.
class _Notice extends StatelessWidget {
  const _Notice({required this.vm});

  final SeatSelectionViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = vm.noticeIsConflict ? theme.colorScheme.error : theme.colorScheme.secondary;
    return Container(
      key: const Key('seat-notice'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            vm.noticeIsConflict ? Icons.error_outline : Icons.info_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(vm.notice!, style: theme.textTheme.bodySmall?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

class _SeatPill extends StatelessWidget {
  const _SeatPill({required this.seat, required this.onRemove});

  final MapSeat seat;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(
        seat.type == SeatType.standard ? seat.label : '${seat.label} · ${seat.type.label}',
      ),
      onDeleted: onRemove,
      deleteButtonTooltipMessage: 'Quitar ${seat.label}',
    );
  }
}
