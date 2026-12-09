import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/layouts/app_shell.dart';
import '../../../core/utils/view_status.dart';
import '../../../core/widgets/async_view.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../../favorites/widgets/favorite_actions.dart';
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
    final favorites = context.watch<FavoritesViewModel>();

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
                  _SectionHeader(total: vm.total, filtered: vm.hasFilters, query: vm.query),
                  const SizedBox(height: 16),
                  CatalogFilters(
                    key: ValueKey(vm.filtersVersion),
                    stacked: isCompact,
                    initialQuery: vm.query,
                    genres: vm.genres,
                    years: vm.years,
                    selectedGenre: vm.genreSlug,
                    selectedYear: vm.year,
                    onQueryChanged: vm.onQueryChanged,
                    onGenreChanged: vm.setGenre,
                    onYearChanged: vm.setYear,
                    selectedSort: vm.sort,
                    onSortChanged: vm.setSort,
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
                      isFavorite: favorites.isFavorite(movie.id),
                      onFavorite: () => toggleFavorite(context, movie),
                    );
                  },
                ),
              )
            else if (vm.status == ViewStatus.empty && vm.hasFilters)
              SliverToBoxAdapter(
                child: _NoResults(query: vm.query, onClear: vm.clearFilters),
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
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.total, required this.filtered, required this.query});

  final int total;
  final bool filtered;
  final String query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noun = total == 1 ? 'película' : 'películas';
    final String summary;
    if (query.isNotEmpty) {
      summary = '$total ${total == 1 ? 'resultado' : 'resultados'} para «$query»';
    } else {
      summary = filtered ? '$total $noun encontradas' : '$total $noun';
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Text('Cartelera', style: theme.textTheme.headlineMedium)),
        Flexible(
          child: Text(
            summary,
            key: const Key('catalog-summary'),
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Empty state when the filters leave nothing: says what was searched and offers a way back.
class _NoResults extends StatelessWidget {
  const _NoResults({required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const Key('catalog-no-results'),
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 40, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            query.isEmpty
                ? 'No encontramos películas con esos filtros.'
                : 'No encontramos películas para «$query».',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onClear,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: const Text('Limpiar filtros'),
          ),
        ],
      ),
    );
  }
}
