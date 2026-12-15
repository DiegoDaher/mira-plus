# Arquitectura (resumen rápido)

```
Flutter:  Screen → ViewModel (ChangeNotifier) → Service → ApiClient (Dio)
             │ HTTP JSON, Bearer token, base URL = Env.apiUrl
AdonisJS: Route /api/v1 → Middleware (auth / role) → Validator (VineJS)
          → Controller → Service → Query / Model (Lucid) → MySQL 8.4
```

## Archivos clave
| Qué | Dónde |
|---|---|
| Rutas | `backend/start/routes.ts` |
| Middleware nombrado | `backend/start/kernel.ts` (`auth`, `role`) |
| Formato de error | `backend/app/exceptions/handler.ts` |
| Ejemplo de capas completo | `movies_controller` → `movie_service` → `queries/movie_query` → `models/movie` |
| Validadores | `backend/app/validators/movie.ts` |
| Seeders | `backend/database/seeders/0N_*.ts` (orden por nombre) |
| Composition root Flutter | `frontend/lib/app.dart` |
| Router + módulos | `frontend/lib/core/router/` |
| Shell responsivo | `frontend/lib/core/layouts/app_shell.dart` |
| Cliente HTTP | `frontend/lib/core/api/api_client.dart` |
| Feature de referencia | `frontend/lib/features/movies/` |
| Búsqueda | `MoviesController.search` → `movie_service.list` → `queries/movie_query.ts` (`MOVIE_SORTS`, relevancia) · `validators/movie.ts` (`searchMoviesValidator`) · Flutter `models/movie_sort.dart`, `CatalogViewModel` (`searchMovies`, `setSort`, `clearFilters`) |
| Favoritos | `favorites_controller` → `favorite_service` (`User.favoriteMovies`) · `validators/favorite.ts` · `exceptions/conflict_exception.ts` · Flutter `features/favorites/` (`FavoritesViewModel` global, `toggleFavorite()`, `FavoriteButton`) |
| Reseñas | `reviews_controller` → `review_service` → `queries/review_query.ts` · `models/review.ts` · `validators/review.ts` · agregados en `MovieQuery.byId` · Flutter `features/reviews/` (`ReviewsFeedViewModel`, `MovieReviewsViewModel`, `MovieReviewsSection`, `RatingStars`) |
| Estrenos | `queries/movie_query.ts` (`upcoming`) · Flutter `screens/upcoming_screen.dart`, `widgets/release_countdown.dart`, `widgets/trailer_button.dart` |
| Auth API | `auth_controller` → `auth_service` (`User.verifyCredentials`, `User.accessTokens`, `TOKEN_TTL` de Recordarme, `last_login_at`) · `validators/auth.ts` (`remember`) |
| Formulario de acceso | Flutter `features/auth/widgets/` (`AuthField` con estados de color, `BrandSubmitButton`, `PasswordStrengthMeter`, `AuthCard` + `BrandBar`, `AuthValidators.passwordStrength`) · tema `core/theme/brand_theme.dart` (`BrandTheme`) y `app_motion.dart` (`AppMotion`) · `core/widgets/shake.dart` · `core/api/token_storage.dart` (sin Recordarme, el token solo vive en memoria) |
| Perfil y preferencias | `profile_controller` → `profile_service` · `models/user_preference.ts` · `validators/profile.ts` · Flutter `features/profile/` |
| Eventos | `events_controller` → `event_service` → `queries/event_query` · `models/event.ts` · `validators/event.ts` · Flutter `features/events/` |
| Cines y salas | `cinemas_controller` → `cinema_service` → `queries/cinema_query` · `models/cinema.ts`, `room.ts`, `seat.ts` · `validators/cinema.ts` · Flutter `features/cinemas/` (`CinemasViewModel`, `CinemaDetailViewModel`, `CinemaCard`, `RoomTile`, `FormatBadge`) |
| Funciones | `showtimes_controller` → `showtime_service` → `queries/showtime_query` (día local → rango UTC, `seatsAvailable`) · `models/showtime.ts` (`CINEMA_ZONE`) · `validators/showtime.ts` · Flutter `features/showtimes/` (`ShowtimesViewModel`, `ShowtimesPanel`, `DateStrip`, `ShowtimeChip`, `MovieShowtimesScreen`) |
| Reservas | `reservations_controller` → `reservation_service` (transacción, `forUpdate`, 409 con detalles) → `queries/reservation_query` (`upcoming`/`past`) · mapa en `showtime_service.seatMap` · `models/reservation.ts`, `SEAT_SURCHARGE` en `models/seat.ts` · `validators/reservation.ts` · Flutter `features/reservations/` (`SeatSelectionViewModel`, `MyReservationsViewModel`, `ReservationDetailViewModel`, `SeatMapView`, `SeatLegend`, `TicketCard`) |
| Admin API (req. 17) | rutas 🛡️ en `start/routes.ts` · `rooms_controller` → `room_service` (mapa generado, VIP, accesibles) · `admin_users_controller` → `admin_user_service` · `admin_stats_controller` → `admin_stats_service` · métodos `store/update/destroy` y `adminIndex` en los controllers existentes · `services/helpers.ts` (`uniqueSlug`, `fieldError`, `assertNoActiveReservations`) · `validators/admin.ts`, `room.ts`, `genre.ts` · `tests/functional/admin_*.spec.ts` |
| Admin UI | Flutter `features/admin/` · `admin_routes.dart` (`adminShellRoute()`) · `models/admin_section.dart` (secciones, iconos y grupos) · `widgets/admin_shell.dart`, `admin_layout.dart` (tarjetas, filas, búsqueda), `admin_form.dart` (`AdminFormCard`, `AdminEditorState`, `ImageUrlField`), `room_layout_preview.dart` · `view_models/admin_view_models.dart` (`AdminListViewModel<T>`, `AdminEditorViewModel<T>`) · un service por área (`admin_catalog`, `admin_venue`, `admin_schedule`, `admin_people`) |
| Loader y bienvenida | `frontend/lib/core/widgets/brand_loader.dart` (`BrandLoader`, usado por `AsyncView`) · `core/widgets/splash_gate.dart` (`SplashGate` en el `builder` de `MaterialApp.router`, `SplashScreen`) · splash nativo: bloque `flutter_native_splash` de `pubspec.yaml` · web: `frontend/web/index.html` + `web/splash/logo.png` |
| PLUS · boleto QR (API) | `tickets_controller` → `ticket_qr_service` (`sign`, `matches`, `window`, `classify`, `checkIn` con `forUpdate`, `attendance`, `scans`) · `models/ticket_scan.ts` · `validators/ticket.ts` · `seeders/11_ticket_seeder.ts` · `tests/functional/plus_tickets.spec.ts` |
| PLUS · boleto QR (Flutter) | `features/plus/`: `models/digital_ticket.dart` (`TicketPhase`), `models/door_check.dart` (`ScanResult`, `DoorRejection`, `ShowtimeAttendance`) · `services/ticket_service.dart`, `ticket_wallet_store.dart`, `brightness_booster.dart`, `door_service.dart` · `view_models/ticket_wallet_view_model.dart` (global), `ticket_qr_view_model.dart`, `door_check_view_model.dart` (+ `AccessLogViewModel`) · `screens/plus_screen.dart`, `digital_tickets_screen.dart`, `ticket_qr_screen.dart`, `door_check_screen.dart`, `admin_access_screen.dart` · `widgets/door_scanner.dart` (`CameraDoorScanner`) |
| Avisos (req. 16) | `notifications_controller` → `notification_service` (`fanOut` con `INSERT IGNORE … SELECT`, `remindReservations`, `visibleTo`) · `models/notification.ts` · `validators/notification.ts` · ganchos en `event_service.create` y `movie_service` · `seeders/12_notification_seeder.ts` · `tests/functional/notifications.spec.ts` · Flutter `features/notifications/` (`NotificationsViewModel` global, `NotificationsScreen`) · campana en `core/layouts/app_shell.dart` |
| Sesión Flutter + guardas | `features/auth/view_models/session_view_model.dart` · `sessionRedirect()` en `core/router/app_router.dart` |

## Para agregar un módulo nuevo (patrón)
1. **Backend:** migración nueva → modelo → validator → query/service → controller → ruta en el grupo `/api/v1` → test funcional.
2. **Frontend:** `features/<x>/models` (fromJson) → `services` (ApiClient) → `view_models` (ViewStatus) → `screens` (AsyncView). Luego se reemplaza su `ComingSoonScreen` en `app_router.dart` y, si hace falta, se registra el service en `app.dart`.

Diagramas completos: `documentation/diagrams/`.
