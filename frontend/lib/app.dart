import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/api/token_storage.dart';
import 'core/health/health_service.dart';
import 'core/health/health_view_model.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/movies/services/movie_service.dart';

/// Composition root: wires ApiClient → Services → ViewModels.
class MiraPlusApp extends StatefulWidget {
  const MiraPlusApp({super.key, this.apiClient});

  /// Injectable for tests.
  final ApiClient? apiClient;

  @override
  State<MiraPlusApp> createState() => _MiraPlusAppState();
}

class _MiraPlusAppState extends State<MiraPlusApp> {
  late final ApiClient _api = widget.apiClient ?? ApiClient(tokenStorage: TokenStorage());
  late final GoRouter _router = createRouter();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _api),
        Provider<MovieService>(create: (_) => MovieService(_api)),
        ChangeNotifierProvider<HealthViewModel>(
          create: (_) => HealthViewModel(HealthService(_api))..check(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Mira+',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
      ),
    );
  }
}
