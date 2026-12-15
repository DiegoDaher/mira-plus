import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../models/movie.dart';
import '../view_models/upcoming_view_model.dart';
import '../widgets/movie_image.dart';
import '../widgets/release_countdown.dart';
import '../widgets/trailer_button.dart';

/// "Estrenos": upcoming releases with date, live countdown and trailer.
class UpcomingScreen extends StatelessWidget {
  const UpcomingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<UpcomingViewModel>();
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: vm.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MonoLabel('Próximamente'),
            const SizedBox(height: 6),
            Text('Estrenos', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Fechas de estreno, cuenta regresiva y trailers de lo que llega a cines.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              emptyMessage: 'No hay estrenos anunciados por ahora.',
              onRetry: vm.load,
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _UpcomingCard(movie: vm.next!, highlighted: true),
                  if (vm.later.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const MonoLabel('Más adelante'),
                    const SizedBox(height: 12),
                    for (final movie in vm.later) ...[
                      _UpcomingCard(movie: movie),
                      const SizedBox(height: 14),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.movie, this.highlighted = false});

  final Movie movie;
  final bool highlighted;

  void _open(BuildContext context) => context.go('/estrenos/${movie.id}');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final release = movie.releaseDate;

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MonoLabel(
          highlighted ? 'Siguiente estreno' : 'Estreno',
          color: highlighted ? theme.colorScheme.secondary : null,
        ),
        const SizedBox(height: 6),
        Text(
          movie.title,
          style: highlighted ? theme.textTheme.displayMedium : theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            if (release != null)
              _Meta(icon: Icons.event_outlined, text: DateFormatEs.long(release)),
            _Meta(icon: Icons.movie_outlined, text: movie.primaryGenre),
            if (movie.classification != null)
              _Meta(icon: Icons.shield_outlined, text: movie.classification!),
          ],
        ),
        if (highlighted) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Text(movie.synopsis, style: theme.textTheme.bodyLarge),
          ),
        ],
        const SizedBox(height: 16),
        if (release != null) ReleaseCountdown(target: release),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            TrailerButton(url: movie.trailerUrl, outlined: !highlighted),
            TextButton.icon(
              onPressed: () => _open(context),
              icon: const Icon(Icons.info_outline, size: 18),
              label: const Text('Ver detalle'),
            ),
          ],
        ),
      ],
    );

    final posterWidth = highlighted ? 220.0 : 130.0;
    final poster = Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: MovieImage(url: movie.posterUrl, title: movie.title),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: highlighted ? theme.colorScheme.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: highlighted ? 180 : 120, child: poster),
                const SizedBox(height: 16),
                info,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: posterWidth, child: poster),
              const SizedBox(width: 24),
              Expanded(child: info),
            ],
          );
        },
      ),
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
