import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../../core/widgets/select_chip.dart';
import '../models/reservation.dart';
import '../services/reservation_service.dart';
import '../view_models/reservations_view_model.dart';
import '../widgets/ticket_card.dart';

/// "Mis reservas" (requirement 15): upcoming tickets, and past or cancelled ones.
class MyReservationsScreen extends StatelessWidget {
  const MyReservationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MyReservationsViewModel>();
    final theme = Theme.of(context);
    final upcoming = vm.scope == ReservationScope.upcoming;

    Future<void> cancel(Reservation reservation) async {
      if (!await confirmCancellation(context, reservation)) return;
      final error = await vm.cancel(reservation);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Reserva cancelada. Tus asientos quedaron libres.')),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MonoLabel('Boletos'),
            const SizedBox(height: 6),
            Text('Mis reservas', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Tus funciones reservadas. Para una nueva, elige un cine o una película.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final scope in ReservationScope.values)
                    SelectChip(
                      label: scope.label,
                      selected: vm.scope == scope,
                      onTap: () => vm.setScope(scope),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              onRetry: vm.load,
              emptyMessage: upcoming
                  ? 'Aún no tienes reservas próximas.'
                  : 'Todavía no hay reservas pasadas ni canceladas.',
              emptyAction: upcoming
                  ? FilledButton.icon(
                      onPressed: () => context.go('/cines'),
                      icon: const Icon(Icons.location_city_outlined, size: 18),
                      label: const Text('Ver cines'),
                    )
                  : null,
              builder: (context) => LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final columns = constraints.maxWidth >= 980 ? 2 : 1;
                  final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final r in vm.reservations)
                        SizedBox(
                          width: width,
                          child: TicketCard(
                            reservation: r,
                            onOpen: () => context.go('/reservas/${r.id}'),
                            onCancel: r.isUpcoming() ? () => cancel(r) : null,
                            cancelling: vm.cancellingId == r.id,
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
