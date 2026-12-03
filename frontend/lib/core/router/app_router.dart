import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/movies/screens/catalog_screen.dart';
import '../../features/movies/screens/movie_detail_screen.dart';
import '../../features/movies/services/movie_service.dart';
import '../../features/movies/view_models/catalog_view_model.dart';
import '../../features/movies/view_models/movie_detail_view_model.dart';
import '../layouts/app_shell.dart';
import '../widgets/coming_soon_screen.dart';
import 'app_modules.dart';

GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/cartelera',
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/cartelera'),
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/cartelera',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ChangeNotifierProvider(
                create: (ctx) => CatalogViewModel(ctx.read<MovieService>())..init(),
                child: const CatalogScreen(),
              ),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return ChangeNotifierProvider(
                    create: (ctx) => MovieDetailViewModel(ctx.read<MovieService>(), id)..load(),
                    child: const MovieDetailScreen(),
                  );
                },
              ),
            ],
          ),
          for (final module in appModules.where((m) => m.path != '/cartelera'))
            GoRoute(
              path: module.path,
              pageBuilder: (context, state) =>
                  NoTransitionPage(child: ComingSoonScreen(module: module)),
            ),
        ],
      ),
    ],
  );
}
