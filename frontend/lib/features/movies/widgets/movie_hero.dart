import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mono_label.dart';
import '../models/movie.dart';
import 'movie_image.dart';

/// Wide banner with the featured movie ("SELECCIÓN ESPECIAL / 2023").
class MovieHero extends StatelessWidget {
  const MovieHero({super.key, required this.movie, required this.onExplore, this.compact = false});

  final Movie movie;
  final VoidCallback onExplore;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: SizedBox(
        height: compact ? 300 : 320,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MovieImage(
              url: movie.heroImageUrl,
              title: movie.title,
              alignment: const Alignment(0, -0.35),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: compact ? Alignment.bottomCenter : Alignment.centerLeft,
                  end: compact ? Alignment.topCenter : Alignment.centerRight,
                  colors: [
                    bg.withValues(alpha: 0.96),
                    bg.withValues(alpha: 0.75),
                    bg.withValues(alpha: 0.15),
                  ],
                  stops: const [0, 0.45, 1],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 18 : 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  MonoLabel('Selección especial / ${movie.year}', color: theme.colorScheme.onSurface),
                  const SizedBox(height: 12),
                  Text(
                    movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: compact ? theme.textTheme.headlineMedium : theme.textTheme.displayMedium,
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Text(
                      movie.synopsis,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      FilledButton(
                        onPressed: onExplore,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Explorar película'),
                            SizedBox(width: 10),
                            Icon(Icons.arrow_forward, size: 18),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (!compact) _GenreBadge(label: movie.primaryGenre),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenreBadge extends StatelessWidget {
  const _GenreBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_border, size: 14, color: theme.colorScheme.secondary),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.secondary)),
        ],
      ),
    );
  }
}
