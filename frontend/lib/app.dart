import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/api/token_storage.dart';
import 'core/health/health_service.dart';
import 'core/health/health_view_model.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/splash_gate.dart';
import 'features/admin/services/admin_catalog_service.dart';
import 'features/admin/services/admin_people_service.dart';
import 'features/admin/services/admin_schedule_service.dart';
import 'features/admin/services/admin_venue_service.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/view_models/session_view_model.dart';
import 'features/cinemas/services/cinema_service.dart';
import 'features/events/services/event_service.dart';
import 'features/favorites/services/favorite_service.dart';
import 'features/favorites/view_models/favorites_view_model.dart';
import 'features/movies/services/movie_service.dart';
import 'features/notifications/services/notification_service.dart';
import 'features/notifications/view_models/notifications_view_model.dart';
import 'features/plus/services/brightness_booster.dart';
import 'features/plus/services/door_service.dart';
import 'features/plus/services/ticket_service.dart';
import 'features/plus/services/ticket_wallet_store.dart';
import 'features/plus/view_models/ticket_wallet_view_model.dart';
import 'features/plus/widgets/door_scanner.dart';
import 'features/profile/services/profile_service.dart';
import 'features/reservations/services/reservation_service.dart';
import 'features/reviews/services/review_service.dart';
import 'features/showtimes/services/showtime_service.dart';

/// Composition root: wires ApiClient → Services → ViewModels.
class MiraPlusApp extends StatefulWidget {
  const MiraPlusApp({super.key, this.apiClient});

  /// Injectable for tests.
  final ApiClient? apiClient;

  @override
  State<MiraPlusApp> createState() => _MiraPlusAppState();
}

class _MiraPlusAppState extends State<MiraPlusApp> {
  final TokenStorage _tokens = TokenStorage();
  late final ApiClient _api = widget.apiClient ?? ApiClient(tokenStorage: _tokens);
  late final SessionViewModel _session = SessionViewModel(AuthService(_api, _tokens))..restore();
  late final FavoritesViewModel _favorites = FavoritesViewModel(FavoriteService(_api), _session);
  // Requirement 16: avisos follow the session; the bell badge reads the unread count.
  late final NotificationsViewModel _notifications =
      NotificationsViewModel(NotificationService(_api), _session);
  late final TicketService _tickets = TicketService(_api);
  // PLUS: the wallet follows the session and keeps the tickets on the device (offline QR).
  late final TicketWalletViewModel _wallet =
      TicketWalletViewModel(_tickets, PrefsTicketWalletStore(), _session);
  late final GoRouter _router = createRouter(_session);

  @override
  void dispose() {
    _router.dispose();
    _favorites.dispose();
    _notifications.dispose();
    _wallet.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _api),
        Provider<MovieService>(create: (_) => MovieService(_api)),
        Provider<ProfileService>(create: (_) => ProfileService(_api)),
        Provider<EventService>(create: (_) => EventService(_api)),
        Provider<ReviewService>(create: (_) => ReviewService(_api)),
        Provider<CinemaService>(create: (_) => CinemaService(_api)),
        Provider<ShowtimeService>(create: (_) => ShowtimeService(_api)),
        Provider<ReservationService>(create: (_) => ReservationService(_api)),
        // Requirement 17: admin panel (writes need the admin role).
        Provider<AdminCatalogService>(create: (_) => AdminCatalogService(_api)),
        Provider<AdminVenueService>(create: (_) => AdminVenueService(_api)),
        Provider<AdminScheduleService>(create: (_) => AdminScheduleService(_api)),
        Provider<AdminPeopleService>(create: (_) => AdminPeopleService(_api)),
        // PLUS · boleto digital con QR.
        Provider<TicketService>.value(value: _tickets),
        Provider<BrightnessBooster>(create: (_) => DeviceBrightnessBooster()),
        Provider<DoorService>(create: (_) => DoorService(_api)),
        Provider<DoorScanner>(create: (_) => CameraDoorScanner()),
        ChangeNotifierProvider<SessionViewModel>.value(value: _session),
        ChangeNotifierProvider<FavoritesViewModel>.value(value: _favorites),
        ChangeNotifierProvider<NotificationsViewModel>.value(value: _notifications),
        ChangeNotifierProvider<TicketWalletViewModel>.value(value: _wallet),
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
        // Bienvenida animada mientras restore() resuelve la sesión.
        builder: (context, child) => SplashGate(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
