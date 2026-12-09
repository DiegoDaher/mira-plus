import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../favorites/widgets/favorite_actions.dart';
import '../../reviews/widgets/movie_reviews_section.dart';
import '../models/movie.dart';
import '../view_models/movie_detail_view_model.dart';
import '../widgets/movie_image.dart';
import '../widgets/release_countdown.dart';
import '../widgets/trailer_button.dart';

/// Movie detail fed by GET /movies/:id.
class MovieDetailScreen extends StatelessWidget {
  const MovieDetailScreen({
    super.key,
    this.backPath = '/cartelera',
    this.backLabel = 'Volver a la cartelera',
  });

  /// Where "back" goes: the detail is reachable from Cartelera and Estrenos.
  final String backPath;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MovieDetailViewModel>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(backPath),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(backLabel),
          ),
          const SizedBox(height: 12),
          AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Detail(movie: vm.movie!, showtimesPath: '$backPath/${vm.movie!.id}/funciones'),
                const SizedBox(height: 40),
                MovieReviewsSection(movie: vm.movie!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.movie, required this.showtimesPath});

  final Movie movie;

  /// Where "Ver funciones" goes (requirement 14).
  final String showtimesPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final poster = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: MovieImage(url: movie.posterUrl, title: movie.title),
      ),
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MonoLabel(movie.isUpcoming ? 'Próximamente' : 'En cartelera'),
        const SizedBox(height: 10),
        Text(movie.title, style: theme.textTheme.displayMedium),
        const SizedBox(height: 14),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _Meta(icon: Icons.calendar_today_outlined, text: '${movie.year}'),
            if (movie.isUpcoming && movie.releaseDate != null)
              _Meta(
                icon: Icons.event_outlined,
                text: 'Estreno: ${DateFormatEs.long(movie.releaseDate!)}',
              ),
            _Meta(icon: Icons.schedule, text: movie.durationLabel),
            if (movie.classification != null)
              _Meta(icon: Icons.shield_outlined, text: 'Clasificación ${movie.classification}'),
            if (movie.rating != null)
              _Meta(icon: Icons.star_border, text: movie.rating!.toStringAsFixed(1)),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final g in movie.genres) Chip(label: Text(g.name))],
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(movie.synopsis, style: theme.textTheme.bodyLarge),
        ),
        if (movie.isUpcoming && movie.isUnreleased()) ...[
          const SizedBox(height: 24),
          const MonoLabel('Faltan'),
          const SizedBox(height: 10),
          ReleaseCountdown(target: movie.releaseDate!),
        ],
        const SizedBox(height: 28),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            TrailerButton(url: movie.trailerUrl),
            FavoriteButton(movie: movie),
            if (movie.isUpcoming && movie.isUnreleased())
              const Tooltip(
                message: 'Las funciones abren el día del estreno',
                child: OutlinedButton(onPressed: null, child: Text('Ver funciones')),
              )
            else
              FilledButton.icon(
                onPressed: () => context.go(showtimesPath),
                icon: const Icon(Icons.event_seat_outlined, size: 18),
                label: const Text('Ver funciones'),
              ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: SizedBox(width: 220, child: poster)),
              const SizedBox(height: 24),
              info,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 280, child: poster),
            const SizedBox(width: 36),
            Expanded(child: info),
          ],
        );
      },
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.secondary),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
