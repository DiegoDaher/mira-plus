import 'package:material_ui/material_ui.dart';

import '../models/review.dart';

/// 1–5 stars. Read-only when [onChanged] is null; otherwise each star is a button.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.value, this.size = 18, this.onChanged});

  /// 0–5; read-only mode rounds halves (4.5 shows a half star).
  final double value;
  final double size;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;
    final muted = Theme.of(context).colorScheme.outline;

    IconData iconFor(int star) {
      if (value >= star) return Icons.star_rounded;
      if (onChanged == null && value >= star - 0.5) return Icons.star_half_rounded;
      return Icons.star_outline_rounded;
    }

    final stars = [
      for (var star = Review.minRating; star <= Review.maxRating; star++)
        onChanged == null
            ? Icon(iconFor(star), size: size, color: value >= star - 0.5 ? color : muted)
            : IconButton(
                key: Key('rating-star-$star'),
                tooltip: '$star ${star == 1 ? 'estrella' : 'estrellas'}',
                visualDensity: VisualDensity.compact,
                onPressed: () => onChanged!(star),
                icon: Icon(iconFor(star), size: size, color: value >= star ? color : muted),
              ),
    ];

    return Semantics(
      label: 'Calificación: ${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)} de ${Review.maxRating}',
      child: Row(mainAxisSize: MainAxisSize.min, children: stars),
    );
  }
}
