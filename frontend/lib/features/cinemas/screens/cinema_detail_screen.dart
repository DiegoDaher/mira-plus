import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../events/widgets/event_type_badge.dart' show EventMeta;
import '../models/cinema.dart';
import '../view_models/cinemas_view_model.dart';
import '../widgets/room_tile.dart';

/// A cinema (GET /cinemas/:id): address, rooms and their capacity.
class CinemaDetailScreen extends StatelessWidget {
  const CinemaDetailScreen({super.key, this.showtimes});

  /// The showtimes block, placed under the rooms.
  final Widget? showtimes;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CinemaDetailViewModel>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go('/cines'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Todos los cines'),
          ),
          const SizedBox(height: 12),
          AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
            builder: (context) => _Detail(cinema: vm.cinema!, showtimes: showtimes),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.cinema, this.showtimes});

  final Cinema cinema;
  final Widget? showtimes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MonoLabel(cinema.city ?? 'Sucursal'),
        const SizedBox(height: 6),
        Text(cinema.name, style: theme.textTheme.displayMedium),
        const SizedBox(height: 12),
        if (cinema.address != null)
          EventMeta(
            icon: Icons.place_outlined,
            text: [cinema.address, cinema.city].whereType<String>().join(' · '),
          ),
        const SizedBox(height: 6),
        EventMeta(
          icon: Icons.event_seat_outlined,
          text: '${cinema.roomTotal} salas · ${cinema.seatTotal} lugares en total',
        ),
        const SizedBox(height: 28),
        Text('Salas', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 560
                ? 2
                : 1;
            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final room in cinema.rooms)
                  SizedBox(
                    width: width,
                    child: RoomTile(room: room),
                  ),
              ],
            );
          },
        ),
        if (showtimes != null) ...[const SizedBox(height: 32), showtimes!],
      ],
    );
  }
}
