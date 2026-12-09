import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/layouts/app_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/view_status.dart';
import '../../../core/widgets/async_view.dart';
import '../../auth/view_models/session_view_model.dart';
import '../models/review.dart';
import '../view_models/reviews_feed_view_model.dart';
import '../widgets/movie_reviews_section.dart' show confirmDeleteReview;
import '../widgets/review_card.dart';

/// /resenas (public): what the community thinks, newest first.
/// Reviews are written from each movie's detail; here your own can be edited or deleted.
class ReviewsFeedScreen extends StatelessWidget {
  const ReviewsFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReviewsFeedViewModel>();
    final session = context.watch<SessionViewModel>();
    final userId = session.isAuthenticated ? session.user?.id : null;
    final isAdmin = session.user?.isAdmin ?? false;
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < AppShell.desktopBreakpoint - 220;
        final padding = isCompact ? 16.0 : 28.0;

        final filter = DropdownButtonFormField<int?>(
          key: const Key('reviews-movie-filter'),
          initialValue: vm.movieId,
          isExpanded: true,
          onChanged: vm.setMovie,
          borderRadius: BorderRadius.circular(AppRadius.md),
          dropdownColor: theme.colorScheme.surfaceContainerHighest,
          icon: const Icon(Icons.keyboard_arrow_down, size: 20),
          style: theme.textTheme.labelMedium,
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Película: todas')),
            for (final m in vm.movieOptions)
              DropdownMenuItem<int?>(value: m.id, child: Text(m.title, overflow: TextOverflow.ellipsis)),
          ],
        );

        return ListView(
          padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Reseñas de la comunidad', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Para escribir la tuya, abre una película y busca la sección «Reseñas».',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: filter),
                        if (vm.status == ViewStatus.ready) ...[
                          const SizedBox(width: 12),
                          Text(
                            '${vm.total} ${vm.total == 1 ? 'reseña' : 'reseñas'}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    AsyncView(
                      status: vm.status,
                      errorMessage: vm.errorMessage,
                      onRetry: vm.load,
                      emptyMessage: vm.movieId == null
                          ? 'Todavía no hay reseñas. Abre una película y publica la primera.'
                          : 'Esta película aún no tiene reseñas.',
                      emptyAction: FilledButton.icon(
                        onPressed: () => context.go(
                          vm.movieId == null ? '/cartelera' : '/cartelera/${vm.movieId}',
                        ),
                        icon: const Icon(Icons.rate_review_outlined, size: 18),
                        label: Text(vm.movieId == null ? 'Ir a la cartelera' : 'Escribir una reseña'),
                      ),
                      builder: (context) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final review in vm.reviews) ...[
                            ReviewCard(
                              review: review,
                              showMovie: true,
                              isMine: review.author.id == userId,
                              onOpenMovie: () => context.go('/cartelera/${review.movie.id}'),
                              onEdit: review.author.id == userId
                                  ? () => context.go('/cartelera/${review.movie.id}')
                                  : null,
                              onDelete: review.author.id == userId || isAdmin
                                  ? () => _delete(context, vm, review)
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (vm.hasMore)
                            Center(
                              child: OutlinedButton(
                                onPressed: vm.loadingMore ? null : vm.loadMore,
                                child: Text(vm.loadingMore ? 'Cargando…' : 'Cargar más'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, ReviewsFeedViewModel vm, Review review) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDeleteReview(context)) return;
    final error = await vm.remove(review);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'La reseña se eliminó.')));
  }
}
