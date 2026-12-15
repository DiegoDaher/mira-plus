import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../movies/models/movie.dart';
import '../view_models/favorites_view_model.dart';

/// One entry point for every heart in the app (Cartelera, detail, /favoritos).
///
/// Guests get a SnackBar that takes them to login and back; errors from the
/// API are shown in a SnackBar after the optimistic change is rolled back.
Future<void> toggleFavorite(BuildContext context, Movie movie) async {
  final favorites = context.read<FavoritesViewModel>();
  final messenger = ScaffoldMessenger.of(context);

  if (!favorites.isSignedIn) {
    final from = GoRouterState.of(context).uri.toString();
    final router = GoRouter.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Inicia sesión para guardar tus favoritos.'),
          action: SnackBarAction(
            label: 'Iniciar sesión',
            onPressed: () => router.go(Uri(path: '/login', queryParameters: {'from': from}).toString()),
          ),
        ),
      );
    return;
  }

  final wasFavorite = favorites.isFavorite(movie.id);
  final error = await favorites.toggle(movie);
  messenger.hideCurrentSnackBar();
  if (error != null) {
    messenger.showSnackBar(SnackBar(content: Text(error)));
  } else if (wasFavorite) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('«${movie.title}» salió de tus favoritos.'),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => favorites.toggle(movie)),
      ),
    );
  }
}

/// "Guardar en favoritos" / "En favoritos" button for the movie detail.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesViewModel>();
    final saved = favorites.isFavorite(movie.id);
    return OutlinedButton.icon(
      key: const Key('favorite-button'),
      onPressed: favorites.isBusy(movie.id) ? null : () => toggleFavorite(context, movie),
      icon: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 18),
      label: Text(saved ? 'En favoritos' : 'Guardar en favoritos'),
    );
  }
}
