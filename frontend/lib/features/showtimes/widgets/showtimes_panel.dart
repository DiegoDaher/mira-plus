import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../movies/widgets/movie_image.dart';
import '../view_models/showtimes_view_model.dart';
import 'date_strip.dart';
import 'showtime_chip.dart';

/// Date strip + showtimes of the selected day, grouped by cinema or movie.
/// Tapping a showtime opens the seat selection (/reservas/funcion/:id).
class ShowtimesPanel extends StatelessWidget {
  const ShowtimesPanel({super.key, this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShowtimesViewModel>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(title!, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
        ],
        DateStrip(days: vm.days, selected: vm.selectedDate, onSelected: vm.selectDate),
        const SizedBox(height: 18),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'No hay funciones este día.',
          emptyAction: vm.isLastDay
              ? null
              : OutlinedButton.icon(
                  onPressed: vm.nextDay,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Ver el día siguiente'),
                ),
          builder: (context) => Column(
            children: [
              for (final group in vm.groups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _GroupCard(group: group, byCinema: vm.movieId != null),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.byCinema});

  final ShowtimeGroup group;

  /// Movie mode: the header is the cinema. Cinema mode: the header is the movie.
  final bool byCinema;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = group.first;
    final header = byCinema
        ? Row(
            children: [
              Icon(Icons.location_city_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(first.cinema.name, style: theme.textTheme.titleMedium),
                    if (first.cinema.address != null)
                      Text(first.cinema.address!, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          )
        : Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox(
                  width: 44,
                  height: 66,
                  child: MovieImage(url: first.movie.posterUrl, title: first.movie.title),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(first.movie.title, style: theme.textTheme.titleMedium),
                    Text(
                      [
                        if (first.movie.classification != null) first.movie.classification!,
                        if (first.movie.durationMin != null) '${first.movie.durationMin} min',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final s in group.showtimes)
                ShowtimeChip(showtime: s, onTap: () => context.go('/reservas/funcion/${s.id}')),
            ],
          ),
        ],
      ),
    );
  }
}
