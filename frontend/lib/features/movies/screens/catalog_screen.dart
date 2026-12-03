import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/layouts/app_shell.dart';
import '../../../core/utils/view_status.dart';
import '../../../core/widgets/async_view.dart';
import '../models/movie.dart';
import '../view_models/catalog_view_model.dart';
import '../widgets/catalog_filters.dart';
import '../widgets/movie_hero.dart';
import '../widgets/movie_poster_card.dart';

/// Cartelera: hero + search/filters + poster grid, all fed by GET /movies.
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CatalogViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < AppShell.desktopBreakpoint - 220;
        final padding = isCompact ? 16.0 : 28.0;

        // Nothing loaded yet (first load or API down): one full-page state.
        if (!vm.isBootstrapped && vm.status != ViewStatus.ready) {
          return AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            emptyMessage: 'Aún no hay películas en la cartelera.',
            onRetry: vm.retry,
            builder: (_) => const SizedBox.shrink(),
          );
        }

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 8, padding, 0),
              sliver: SliverList.list(
                children: [
                  if (vm.featured != null)
                    MovieHero(
                      movie: vm.featured!,
                      compact: isCompact,
                      onExplore: () => _openMovie(context, vm.featured!),
                    ),
                  const SizedBox(height: 36),
                  _SectionHeader(total: vm.total, filtered: vm.hasFilters),
                  const SizedBox(height: 16),
                  CatalogFilters(
                    stacked: isCompact,
                    genres: vm.genres,
                    years: vm.years,
                    selectedGenre: vm.genreSlug,
                    selectedYear: vm.year,
                    onQueryChanged: vm.onQueryChanged,
                    onGenreChanged: vm.setGenre,
                    onYearChanged: vm.setYear,
                  ),
                  const SizedBox(height: 22),
                ],
              ),
            ),
            if (vm.status == ViewStatus.ready)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding, 0, padding, 32),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isCompact ? 220 : 250,
                    mainAxisSpacing: 26,
                    crossAxisSpacing: isCompact ? 14 : 20,
                    childAspectRatio: 0.52,
                  ),
                  itemCount: vm.movies.length,
                  itemBuilder: (context, i) {
                    final movie = vm.movies[i];
                    return MoviePosterCard(
                      movie: movie,
                      onTap: () => _openMovie(context, movie),
                      onFavorite: () => _favoriteSoon(context),
                    );
                  },
                ),
              )
            else
              SliverToBoxAdapter(
                child: AsyncView(
                  status: vm.status,
                  errorMessage: vm.errorMessage,
                  emptyMessage: 'No encontramos películas con esos filtros.',
                  onRetry: vm.retry,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 0, padding, 28),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Programación ficticia para la clase; no representa la cartelera actual de un cine.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openMovie(BuildContext context, Movie movie) => context.go('/cartelera/${movie.id}');

  void _favoriteSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Inicia sesión para guardar favoritos (disponible pronto).')),
      );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.total, required this.filtered});

  final int total;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noun = total == 1 ? 'película' : 'películas';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Text('Cartelera', style: theme.textTheme.headlineMedium)),
        Text(filtered ? '$total $noun encontradas' : '$total $noun', style: theme.textTheme.bodySmall),
      ],
    );
  }
}
