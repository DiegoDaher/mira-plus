import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/movie.dart';
import 'movie_image.dart';

class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    required this.onFavorite,
    this.isFavorite = false,
  });

  final Movie movie;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MovieImage(url: movie.posterUrl, title: movie.title),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: _ExploreButton(onTap: onTap),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                movie.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ),
            SizedBox(
              width: 32,
              height: 24,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
                onPressed: onFavorite,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('${movie.year} · ${movie.primaryGenre}', style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _ExploreButton extends StatelessWidget {
  const _ExploreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.play_arrow_outlined, size: 18, color: theme.colorScheme.onSurface),
          const SizedBox(width: 6),
          Text('Explorar', style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}
