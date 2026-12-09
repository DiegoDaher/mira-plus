import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../movies/models/movie.dart';
import '../view_models/movie_reviews_view_model.dart';
import 'rating_stars.dart';
import 'review_card.dart';
import 'review_form.dart';

/// Reviews block under the movie detail: community score, your review and the list.
class MovieReviewsSection extends StatelessWidget {
  const MovieReviewsSection({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MovieReviewsViewModel>();
    final theme = Theme.of(context);
    final count = movie.reviewsCount ?? vm.total;
    final avg = movie.reviewsAvg;
    final mine = vm.myReview;

    return Column(
      key: const Key('movie-reviews'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reseñas', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 4,
          children: [
            RatingStars(value: avg ?? 0, size: 20),
            Text(
              avg == null
                  ? 'Sin calificaciones todavía'
                  : '${avg.toStringAsFixed(1)} de 5 · $count ${count == 1 ? 'reseña' : 'reseñas'}',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!vm.isSignedIn)
                _SignInPrompt(onSignIn: () => _goToLogin(context))
              else if (vm.showForm)
                ReviewForm(
                  key: ValueKey('form-${mine?.id}-${vm.editing}'),
                  initial: vm.editing ? mine : null,
                  submitting: vm.submitting,
                  fieldErrors: vm.fieldErrors,
                  formError: vm.formError,
                  onCancel: vm.editing ? vm.cancelEditing : null,
                  onSubmit: (rating, comment) => vm.submit(rating: rating, comment: comment),
                ),
              const SizedBox(height: 18),
              AsyncView(
                status: vm.status,
                errorMessage: vm.errorMessage,
                onRetry: vm.load,
                emptyMessage: 'Nadie ha reseñado esta película. ¡Sé la primera persona!',
                builder: (context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final review in vm.reviews) ...[
                      ReviewCard(
                        review: review,
                        isMine: review.id == mine?.id,
                        onEdit: review.id == mine?.id && !vm.editing ? vm.startEditing : null,
                        onDelete: review.id == mine?.id ? () => _confirmDelete(context, vm) : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (vm.hasMore)
                      Center(
                        child: OutlinedButton(
                          onPressed: vm.loadingMore ? null : vm.loadMore,
                          child: Text(vm.loadingMore ? 'Cargando…' : 'Ver más reseñas'),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _goToLogin(BuildContext context) {
    final from = GoRouterState.of(context).uri.toString();
    context.go(Uri(path: '/login', queryParameters: {'from': from}).toString());
  }

  Future<void> _confirmDelete(BuildContext context, MovieReviewsViewModel vm) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await confirmDeleteReview(context);
    if (!ok) return;
    final error = await vm.removeMine();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Tu reseña se eliminó.')));
  }
}

/// Shared confirmation for deleting a review (detail and feed).
Future<bool> confirmDeleteReview(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Eliminar la reseña?'),
      content: const Text('Se borra para todos y no se puede deshacer.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
      ],
    ),
  );
  return result ?? false;
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Text('¿Ya la viste? Califícala y cuenta qué te pareció.', style: theme.textTheme.bodyMedium),
            OutlinedButton.icon(
              onPressed: onSignIn,
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Inicia sesión para reseñar'),
            ),
          ],
        ),
      ),
    );
  }
}
