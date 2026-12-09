import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../movies/widgets/movie_image.dart';
import '../models/review.dart';
import 'rating_stars.dart';

/// One review: author, stars, date and comment. In the feed it also shows the movie.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.review,
    this.isMine = false,
    this.showMovie = false,
    this.onOpenMovie,
    this.onEdit,
    this.onDelete,
  });

  final Review review;
  final bool isMine;
  final bool showMovie;
  final VoidCallback? onOpenMovie;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateFormatEs.long(review.createdAt);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showMovie)
          InkWell(
            onTap: onOpenMovie,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                review.movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.secondary),
              ),
            ),
          ),
        Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: theme.colorScheme.primary,
              child: Text(review.author.initial, style: theme.textTheme.labelMedium),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isMine ? '${review.author.displayName} (tú)' : review.author.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ),
            RatingStars(value: review.rating.toDouble(), size: 16),
          ],
        ),
        const SizedBox(height: 10),
        Text(review.comment, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                review.wasEdited ? '$date · editada' : date,
                style: theme.textTheme.bodySmall,
              ),
            ),
            if (onEdit != null)
              TextButton(onPressed: onEdit, child: const Text('Editar')),
            if (onDelete != null)
              TextButton(
                onPressed: onDelete,
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                child: const Text('Eliminar'),
              ),
          ],
        ),
      ],
    );

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: showMovie
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: onOpenMovie,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: SizedBox(
                        width: 56,
                        height: 84,
                        child: MovieImage(url: review.movie.posterUrl, title: review.movie.title),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
    );
  }
}
