import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../movies/widgets/movie_image.dart';
import '../models/cinema_event.dart';
import 'event_type_badge.dart';

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, required this.onTap});

  final CinemaEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final movies = event.movieTotal;
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  width: 92,
                  child: AspectRatio(
                    aspectRatio: 2 / 3,
                    child: MovieImage(url: event.posterUrl, title: event.title),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        EventTypeBadge(event.type),
                        if (event.isHappening())
                          Text('EN CURSO',
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: theme.colorScheme.tertiary)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(event.title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    EventMeta(
                      icon: Icons.event_outlined,
                      text: DateFormatEs.range(event.startsAt, event.endsAt),
                    ),
                    if (event.cinema != null) ...[
                      const SizedBox(height: 4),
                      EventMeta(icon: Icons.place_outlined, text: event.cinema!.name),
                    ],
                    const SizedBox(height: 4),
                    EventMeta(
                      icon: Icons.confirmation_number_outlined,
                      text: movies == 0
                          ? event.priceLabel
                          : '${event.priceLabel} · $movies ${movies == 1 ? 'película' : 'películas'}',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
