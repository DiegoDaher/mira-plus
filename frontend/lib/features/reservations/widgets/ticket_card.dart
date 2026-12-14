import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../events/widgets/event_type_badge.dart' show EventMeta;
import '../../movies/widgets/movie_image.dart';
import '../models/reservation.dart';

/// Ticket of "Mis reservas": movie, code, when, where, seats and total.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.reservation,
    required this.onOpen,
    this.onCancel,
    this.cancelling = false,
  });

  final Reservation reservation;
  final VoidCallback onOpen;

  /// Null hides the button (past or cancelled tickets).
  final VoidCallback? onCancel;
  final bool cancelling;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = reservation;
    final s = r.showtime;
    return Opacity(
      opacity: r.isCancelled ? 0.7 : 1,
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(
                    width: 72,
                    height: 108,
                    child: MovieImage(url: s.movie.posterUrl, title: s.movie.title),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ReservationStatusBadge(reservation: r),
                          Text(r.code, style: theme.textTheme.labelSmall),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(s.movie.title, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 6),
                      EventMeta(
                        icon: Icons.event_outlined,
                        text:
                            '${DateFormatEs.weekdayDay(s.startsAt)} · ${DateFormatEs.time(s.startsAt)}',
                      ),
                      const SizedBox(height: 4),
                      EventMeta(
                        icon: Icons.place_outlined,
                        text: '${s.cinema.name} · ${s.room.name} · ${s.room.format.label}',
                      ),
                      const SizedBox(height: 4),
                      EventMeta(
                        icon: Icons.event_seat_outlined,
                        text: '${r.seats.join(', ')} · ${r.ticketsLabel} · ${r.totalLabel}',
                      ),
                      if (onCancel != null) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: cancelling
                              ? const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                )
                              : TextButton.icon(
                                  onPressed: onCancel,
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Cancelar'),
                                ),
                        ),
                      ],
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

/// "CONFIRMADA" · "CANCELADA" · "ENTRADA REGISTRADA" (PLUS) · "VISTA" pill.
class ReservationStatusBadge extends StatelessWidget {
  const ReservationStatusBadge({super.key, required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (label, color) = reservation.isCancelled
        ? ('Cancelada', scheme.error)
        : reservation.isCheckedIn
        ? ('Entrada registrada', scheme.secondary)
        : reservation.isUpcoming()
        ? ('Confirmada', scheme.tertiary)
        : ('Vista', scheme.onSurfaceVariant);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}

/// Asks before cancelling. Returns true when the user confirms.
Future<bool> confirmCancellation(BuildContext context, Reservation reservation) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Cancelar esta reserva?'),
      content: Text(
        'Se liberarán ${reservation.seats.join(', ')} de ${reservation.showtime.movie.title}. '
        'Esta acción no se puede deshacer.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Conservar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Sí, cancelar'),
        ),
      ],
    ),
  );
  return answer ?? false;
}
