import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../movies/models/movie.dart';
import '../../movies/widgets/movie_image.dart';
import '../../movies/widgets/release_countdown.dart';
import '../models/cinema_event.dart';
import '../view_models/events_view_model.dart';
import '../widgets/event_type_badge.dart';

/// Event detail fed by GET /events/:id, with the program in screening order.
class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventDetailViewModel>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go('/eventos'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Volver a eventos'),
          ),
          const SizedBox(height: 12),
          AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
            builder: (context) => _Detail(event: vm.event!),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.event});

  final CinemaEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cinema = event.cinema;
    final upcoming = event.startsAt.isAfter(DateTime.now());

    final poster = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: MovieImage(url: event.posterUrl, title: event.title),
      ),
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EventTypeBadge(event.type),
        const SizedBox(height: 12),
        Text(event.title, style: theme.textTheme.displayMedium),
        const SizedBox(height: 16),
        EventMeta(
          icon: Icons.event_outlined,
          text: DateFormatEs.range(event.startsAt, event.endsAt),
        ),
        if (cinema != null) ...[
          const SizedBox(height: 6),
          EventMeta(
            icon: Icons.place_outlined,
            text: [cinema.name, cinema.address, cinema.city].whereType<String>().join(' · '),
          ),
        ],
        const SizedBox(height: 6),
        EventMeta(icon: Icons.confirmation_number_outlined, text: event.priceLabel),
        if (event.capacity != null) ...[
          const SizedBox(height: 6),
          EventMeta(icon: Icons.groups_outlined, text: 'Cupo: ${event.capacity} personas'),
        ],
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Text(event.description, style: theme.textTheme.bodyLarge),
        ),
        const SizedBox(height: 22),
        if (upcoming) ...[
          const MonoLabel('Comienza en'),
          const SizedBox(height: 10),
          ReleaseCountdown(target: event.startsAt),
        ] else if (event.isHappening())
          Text('¡En curso ahora!',
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.tertiary)),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 640) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 200, child: poster),
                  const SizedBox(height: 24),
                  info,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 260, child: poster),
                const SizedBox(width: 36),
                Expanded(child: info),
              ],
            );
          },
        ),
        if (event.movies.isNotEmpty) ...[
          const SizedBox(height: 36),
          const MonoLabel('Programa'),
          const SizedBox(height: 6),
          Text(
            event.movies.length == 1 ? 'Película' : 'Películas en orden de proyección',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          for (final (index, movie) in event.movies.indexed) ...[
            _ProgramItem(position: index + 1, movie: movie),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _ProgramItem extends StatelessWidget {
  const _ProgramItem({required this.position, required this.movie});

  final int position;
  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final path = movie.isUpcoming ? '/estrenos/${movie.id}' : '/cartelera/${movie.id}';
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(path),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    position.toString().padLeft(2, '0'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: 'JetBrainsMono',
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: 46,
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: MovieImage(url: movie.posterUrl, title: movie.title),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(movie.title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        [
                          movie.durationLabel,
                          movie.primaryGenre,
                          if (movie.classification != null) movie.classification!,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
