import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/view_status.dart';
import '../../../core/widgets/mono_label.dart';
import '../../movies/view_models/movie_detail_view_model.dart';
import '../../movies/widgets/movie_image.dart';
import '../widgets/showtimes_panel.dart';

/// "Funciones" of one movie (requirement 14): pick a day, then a cinema and a time.
class MovieShowtimesScreen extends StatelessWidget {
  const MovieShowtimesScreen({super.key, required this.backPath});

  /// The movie detail this screen came from.
  final String backPath;

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<MovieDetailViewModel>();
    final theme = Theme.of(context);
    final movie = detail.status == ViewStatus.ready ? detail.movie : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(backPath),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Volver a la película'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (movie != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(
                    width: 56,
                    height: 84,
                    child: MovieImage(url: movie.posterUrl, title: movie.title),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MonoLabel('Funciones'),
                    const SizedBox(height: 6),
                    Text(movie?.title ?? 'Horarios', style: theme.textTheme.headlineMedium),
                    if (movie != null)
                      Text(
                        [
                          if (movie.classification != null) movie.classification!,
                          movie.durationLabel,
                        ].join(' · '),
                        style: theme.textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const ShowtimesPanel(),
        ],
      ),
    );
  }
}
