import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/layouts/app_shell.dart';
import '../../../core/widgets/async_view.dart';
import '../../movies/widgets/movie_poster_card.dart';
import '../view_models/favorites_view_model.dart';
import '../widgets/favorite_actions.dart';

/// /favoritos (requires a session): the movies the user saved, newest first.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FavoritesViewModel>();
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < AppShell.desktopBreakpoint - 220;
        final padding = isCompact ? 16.0 : 28.0;
        final count = vm.movies.length;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 16, padding, 22),
              sliver: SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: Text('Mis favoritos', style: theme.textTheme.headlineMedium)),
                    if (count > 0)
                      Text(
                        '$count ${count == 1 ? 'película' : 'películas'}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            if (count > 0)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding, 0, padding, 32),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isCompact ? 220 : 250,
                    mainAxisSpacing: 26,
                    crossAxisSpacing: isCompact ? 14 : 20,
                    childAspectRatio: 0.52,
                  ),
                  itemCount: count,
                  itemBuilder: (context, i) {
                    final movie = vm.movies[i];
                    return MoviePosterCard(
                      movie: movie,
                      isFavorite: true,
                      onTap: () => context.go('/cartelera/${movie.id}'),
                      onFavorite: () => toggleFavorite(context, movie),
                    );
                  },
                ),
              )
            else
              SliverToBoxAdapter(
                child: AsyncView(
                  status: vm.status,
                  errorMessage: vm.errorMessage,
                  onRetry: vm.load,
                  emptyMessage: 'Aún no tienes favoritos. Toca el corazón de una película para guardarla aquí.',
                  emptyAction: FilledButton.icon(
                    onPressed: () => context.go('/cartelera'),
                    icon: const Icon(Icons.local_movies_outlined, size: 18),
                    label: const Text('Ir a la cartelera'),
                  ),
                  builder: (_) => const SizedBox.shrink(),
                ),
              ),
          ],
        );
      },
    );
  }
}
