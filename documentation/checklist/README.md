# Checklist de avance — Mira+ (MOVIES APP)

Registro del avance del proyecto contra lo que piden el documento [*UTD Unit III · Movies App · Formato Final*](https://smart-device-study-guide.vercel.app/materiales/UTD_Unit_III_Movies_App_Formato_Final.docx) y la [página del proyecto](https://smart-device-study-guide.vercel.app/partial-3/project/).

**Última actualización:** 2026-12-11 · **Semana en curso:** 6

## Cómo se usa

- **Estados:** ✅ hecho y con evidencia · 🟡 en progreso o parcial · ⬜ pendiente.
- **Regla:** un ítem pasa a ✅ solo si la columna *Evidencia* enlaza algo que se pueda comprobar: un archivo del repo, un test, una respuesta HTTP en [`../evidence/`](../evidence/), una captura, un commit o una rama. Sin evidencia, el ítem se queda en 🟡.
- **Responsable:** quien lleva el ítem y lo defiende en la presentación. Está en `_por asignar_` hasta que el equipo lo decida. Cada integrante debe tener commits propios en sus ítems (requisito 19).
- **Cuándo actualizarlo:** al fusionar cada PR, en el mismo PR. Cambia el estado, agrega la evidencia y anota la semana en la [bitácora](#bitácora-semanal).

## Resumen

| Bloque | Avance |
|---|---|
| Requisitos esenciales | ✅ 19 · 🟡 1 (de 20) |
| Actividades semanales | 🟡 01 · ✅ 02 · ✅ 03 · 🟡 04 · ✅ 05 · 🟡 06 |
| PLUS | ✅ Boleto digital con QR ([sección 8](#8-plus-exclusivo)) |
| Tablas de la BD | 14 de 14 sugeridas migradas (más 5 propias) |
| Endpoints de referencia | 20 de 20 |

## 1. Ruta de trabajo por semana

Las seis actividades de la página del proyecto, con su punto de revisión. Las fechas exactas las confirma el docente.

| Semana | Actividad | Qué pide | Punto de revisión | Responsable | Estado | Evidencia |
|---|---|---|---|---|---|---|
| 1 | **01 · Investigar y dar identidad** | Investigar tecnologías, requisitos y casos de uso; identidad; prototipos en Figma; propuesta de PLUS | Prototipos, identidad y propuesta de PLUS | Adriana (casos de uso) | 🟡 | ✅ Identidad: [`assets/brand/`](../../assets/brand/), [frontend/README.md](../../frontend/README.md#identidad) · ✅ Casos de uso: [use-cases.md](../diagrams/use-cases.md) · ✅ Propuesta de PLUS: [plus/](../plus/README.md#propuesta) · ⬜ Enlace a Figma |
| 2 | **02 · Construir el frontend** | Flutter configurado, carpetas, navegación, componentes reutilizables, pantallas con estados de carga, vacío y error | Interfaz navegable en Flutter | _por asignar_ | ✅ | Navegación: [app_router.dart](../../frontend/lib/core/router/app_router.dart), [app_modules.dart](../../frontend/lib/core/router/app_modules.dart) · Estados: [async_view_test.dart](../../frontend/test/core/async_view_test.dart) · Prueba de humo a 390 y 1280 px: [screens_smoke_test.dart](../../frontend/test/features/screens_smoke_test.dart) · Capturas: [cartelera](../evidence/week1-cartelera-desktop.jpg), [celular y detalle](../evidence/week1-mobile-and-detail.jpg) · Favoritos: [favorites_screen.dart](../../frontend/lib/features/favorites/screens/favorites_screen.dart) · Reseñas: [reviews_feed_screen.dart](../../frontend/lib/features/reviews/screens/reviews_feed_screen.dart) y sección en el detalle · Cines: [cinemas_screen.dart](../../frontend/lib/features/cinemas/screens/cinemas_screen.dart), [cinema_detail_screen.dart](../../frontend/lib/features/cinemas/screens/cinema_detail_screen.dart) · Horarios: [movie_showtimes_screen.dart](../../frontend/lib/features/showtimes/screens/movie_showtimes_screen.dart), [showtimes_panel.dart](../../frontend/lib/features/showtimes/widgets/showtimes_panel.dart) · Asientos y boletos: [seat_selection_screen.dart](../../frontend/lib/features/reservations/screens/seat_selection_screen.dart), [my_reservations_screen.dart](../../frontend/lib/features/reservations/screens/my_reservations_screen.dart), [captura del mapa](../evidence/week2-reservations-seat-map-desktop.jpg) · Panel de administración: [admin_shell.dart](../../frontend/lib/features/admin/widgets/admin_shell.dart), [admin_routes.dart](../../frontend/lib/features/admin/admin_routes.dart) · Avisos: [notifications_screen.dart](../../frontend/lib/features/notifications/screens/notifications_screen.dart) · PLUS: [features/plus/](../../frontend/lib/features/plus/) |
| 3 | **03 · Crear API y base de datos** | AdonisJS 6, migraciones, modelos Lucid, controladores, middleware, validadores VineJS, diagrama ER, endpoints probados | API propia, migraciones, diagrama ER y consultas | _por asignar_ | ✅ | [routes.ts](../../backend/start/routes.ts) · [migraciones](../../backend/database/migrations/) · [validadores](../../backend/app/validators/) · [middleware](../../backend/app/middleware/) · [diagrama ER](../diagrams/er.md) · [tests Japa](../../backend/tests/functional/) · `favorites` con 409 reutilizable ([conflict_exception.ts](../../backend/app/exceptions/conflict_exception.ts)) · `reviews` con joins y agregados · `rooms` y `seats` con capacidad por tipo ([cinemas.spec.ts](../../backend/tests/functional/cinemas.spec.ts)) · `showtimes` con filtro por día local ([showtimes.spec.ts](../../backend/tests/functional/showtimes.spec.ts)) · `reservations` y `reservation_seats` con transacción ([reservations.spec.ts](../../backend/tests/functional/reservations.spec.ts)) · `notifications` con `INSERT IGNORE … SELECT` según preferencias ([notifications.spec.ts](../../backend/tests/functional/notifications.spec.ts)) |
| 4 | **04 · Conectar el catálogo** | Integrar por HTTP cartelera, estrenos, búsqueda, categorías y detalle | Contenido dinámico | _por asignar_ | 🟡 | [movie_service.dart](../../frontend/lib/features/movies/services/movie_service.dart) · [catalog_view_model_test.dart](../../frontend/test/features/movies/catalog_view_model_test.dart) · [upcoming_test.dart](../../frontend/test/features/movies/upcoming_test.dart) · [movies.spec.ts](../../backend/tests/functional/movies.spec.ts) · [week1-http-checks.txt](../evidence/week1-http-checks.txt) · Búsqueda: `GET /movies/search` y orden en Cartelera ([week2-search-http-checks.txt](../evidence/week2-search-http-checks.txt)) · Favoritos ([week2-favorites-http-checks.txt](../evidence/week2-favorites-http-checks.txt)) · Reseñas ([week2-reviews-http-checks.txt](../evidence/week2-reviews-http-checks.txt)) |
| 5 | **05 · Integrar reservas y seguridad** | Eventos, cines, salas, horarios y asientos; cuentas y reservas simuladas; permisos; sin doble reserva | Sistema integrado | _por asignar_ | ✅ | Adelantado: eventos ([events.spec.ts](../../backend/tests/functional/events.spec.ts)), cuentas ([auth.spec.ts](../../backend/tests/functional/auth.spec.ts)), rol admin ([week2-events-http-checks.txt](../evidence/week2-events-http-checks.txt)), cines con salas y asientos ([week2-cinemas-http-checks.txt](../evidence/week2-cinemas-http-checks.txt)), horarios ([week2-showtimes-http-checks.txt](../evidence/week2-showtimes-http-checks.txt)), reservas con transacción, 409 concurrente y cancelación ([week2-reservations-http-checks.txt](../evidence/week2-reservations-http-checks.txt)), panel de administración con permisos y reglas de borrado ([week5-admin-http-checks.txt](../evidence/week5-admin-http-checks.txt)), avisos ([week6-notifications-http-checks.txt](../evidence/week6-notifications-http-checks.txt)) |
| 6 | **06 · Demostrar el proyecto y el PLUS** | Terminar el PLUS, pruebas de extremo a extremo, correcciones, documentación, repositorio y defensa | Demostración final | Michelle (PLUS) | 🟡 | PLUS completo: [plus/](../plus/README.md) (propuesta y guion de la demo), [plus_tickets.spec.ts](../../backend/tests/functional/plus_tickets.spec.ts), [test/features/plus/](../../frontend/test/features/plus/), [week6-plus-http-checks.txt](../evidence/week6-plus-http-checks.txt), rama `feature/plus-qr` · Manual de usuario: [manual/](../manual/README.md) (Adriana) · Pendiente: pruebas E2E, presentación |

## 2. Los 20 requisitos esenciales

| # | Requisito | Categoría | Responsable | Semana | Estado | Qué se debe ver (aceptación) | Evidencia |
|---|---|---|---|---|---|---|---|
| 1 | Identidad original | Identidad | _por asignar_ | 1 | ✅ | Nombre del equipo y de la app, logotipo, colores y tipografía aplicados en la app | [`assets/brand/`](../../assets/brand/) (logo y paleta) · [frontend/README.md](../../frontend/README.md#identidad) · fuentes en `frontend/assets/fonts` · [design-tokens](../../curren_repo_context/design-tokens.md) · ampliada con color de advertencia, gradiente de marca y guía de movimiento: [brand_theme.dart](../../frontend/lib/core/theme/brand_theme.dart), [app_motion.dart](../../frontend/lib/core/theme/app_motion.dart) |
| 2 | Flutter conectado a AdonisJS | Integración | _por asignar_ | 1–2 | ✅ | La app lee y escribe datos de la API propia, no JSON estático | `ApiClient` en `frontend/lib/core/` · indicador `/health` · [health.spec.ts](../../backend/tests/functional/health.spec.ts) · [capturas semana 1](../evidence/week1-cartelera-grid.jpg) |
| 3 | Arquitectura REST | Integración | _por asignar_ | 3 | ✅ | Rutas, peticiones, middleware, validadores, controladores y consultas separados | [routes.ts](../../backend/start/routes.ts) · [controllers](../../backend/app/controllers/) · [validators](../../backend/app/validators/) · [middleware](../../backend/app/middleware/) · [arquitectura](../diagrams/architecture.md) |
| 4 | Cartelera actual | Experiencia | _por asignar_ | 2 | ✅ | Póster, clasificación, sinopsis y detalle de cada película | [catalog_screen.dart](../../frontend/lib/features/movies/screens/catalog_screen.dart) · [movie_detail_screen.dart](../../frontend/lib/features/movies/screens/movie_detail_screen.dart) · [week1-mobile-and-detail.jpg](../evidence/week1-mobile-and-detail.jpg) |
| 5 | Próximos estrenos | Experiencia | _por asignar_ | 2 | ✅ | Fecha, tráiler y cuenta regresiva | `GET /movies/upcoming` · [upcoming_screen.dart](../../frontend/lib/features/movies/screens/upcoming_screen.dart) · [release_countdown.dart](../../frontend/lib/features/movies/widgets/release_countdown.dart) · [upcoming_test.dart](../../frontend/test/features/movies/upcoming_test.dart) · [week2-upcoming-http-checks.txt](../evidence/week2-upcoming-http-checks.txt) · rama `feature/movies-upcoming` |
| 6 | Eventos de cine | Experiencia | _por asignar_ | 2 | ✅ | Festivales, premieres, maratones y funciones especiales, con filtro por tipo | `GET /events`, `GET /events/:id` · [events_screen.dart](../../frontend/lib/features/events/screens/events_screen.dart) · [events_test.dart](../../frontend/test/features/events/events_test.dart) · [events.spec.ts](../../backend/tests/functional/events.spec.ts) · [week2-events-http-checks.txt](../evidence/week2-events-http-checks.txt) · rama `feature/events` |
| 7 | Acceso de usuarios | Seguridad | _por asignar_ | 2 | ✅ | Registro, inicio y cierre de sesión | [login_screen.dart](../../frontend/lib/features/auth/screens/login_screen.dart) · [register_screen.dart](../../frontend/lib/features/auth/screens/register_screen.dart) · [session_view_model_test.dart](../../frontend/test/features/auth/session_view_model_test.dart) · [auth.spec.ts](../../backend/tests/functional/auth.spec.ts) · [week2-auth-http-checks.txt](../evidence/week2-auth-http-checks.txt) · rama `feature/auth` · **Formulario interactivo** (campos que cambian de color por estado, Bloq Mayús en ámbar, error con sacudida, botón con gradiente y ✓ al entrar, medidor de fuerza): [auth_field.dart](../../frontend/lib/features/auth/widgets/auth_field.dart), [brand_submit_button.dart](../../frontend/lib/features/auth/widgets/brand_submit_button.dart), [login_screen_test.dart](../../frontend/test/features/auth/login_screen_test.dart) · **Recordarme** (token de 30 días guardado o de 1 día solo en memoria) y **último acceso** (`users.last_login_at`, `previousLoginAt`): [week2-login-http-checks.txt](../evidence/week2-login-http-checks.txt) · capturas: [formulario listo](../evidence/week2-login-desktop.jpg), [éxito](../evidence/week2-login-success-desktop.jpg) · rama `feature/login` |
| 8 | Perfil y preferencias | Experiencia | _por asignar_ | 2 | ✅ | Consultar y actualizar datos y preferencias | [profile_screen.dart](../../frontend/lib/features/profile/screens/profile_screen.dart) · [profile_view_model_test.dart](../../frontend/test/features/profile/profile_view_model_test.dart) · [profile.spec.ts](../../backend/tests/functional/profile.spec.ts) · [week2-profile-http-checks.txt](../evidence/week2-profile-http-checks.txt) · rama `feature/profile` |
| 9 | Búsqueda de películas | Experiencia | _por asignar_ | 4 | ✅ | Buscar por título (parcial), año y género | `GET /movies/search?q=&year=&genre=&sort=` (relevancia: los títulos que empiezan con el texto primero) · Cartelera la usa al escribir, con "N resultados para «x»", orden y "Limpiar filtros": [catalog_screen.dart](../../frontend/lib/features/movies/screens/catalog_screen.dart), [catalog_filters.dart](../../frontend/lib/features/movies/widgets/catalog_filters.dart) · [catalog_view_model_test.dart](../../frontend/test/features/movies/catalog_view_model_test.dart) · [movies.spec.ts](../../backend/tests/functional/movies.spec.ts) · [week2-search-http-checks.txt](../evidence/week2-search-http-checks.txt) · rama `feature/movies-search` |
| 10 | Favoritos | Experiencia | _por asignar_ | 4 | ✅ | Agregar, consultar y eliminar favoritos por usuario | Tabla `favorites` (PK `user_id, movie_id`) · `GET/POST/DELETE /favorites` (🔒, 409 por duplicado, 404 si no era favorito) · pantalla `/favoritos` y corazón en Cartelera y detalle: [favorites_screen.dart](../../frontend/lib/features/favorites/screens/favorites_screen.dart), [favorites_view_model.dart](../../frontend/lib/features/favorites/view_models/favorites_view_model.dart) · [favorites_view_model_test.dart](../../frontend/test/features/favorites/favorites_view_model_test.dart) · [favorites.spec.ts](../../backend/tests/functional/favorites.spec.ts) · [week2-favorites-http-checks.txt](../evidence/week2-favorites-http-checks.txt) · rama `feature/favorites` |
| 11 | Reseñas y calificaciones | Experiencia | _por asignar_ | 4 | ✅ | Publicar opinión y calificar (1–5) | Tabla `reviews` (`unique(user_id, movie_id)`) · `GET /reviews` público con joins · `POST` (🔒, 409 si ya reseñó, 422 si el rating no es 1–5), `PATCH` (solo el autor, 403) y `DELETE` (autor o admin) · `reviewsCount` y `reviewsAvg` en `GET /movies/:id` · feed `/resenas` y sección «Reseñas» en el detalle: [reviews_feed_screen.dart](../../frontend/lib/features/reviews/screens/reviews_feed_screen.dart), [movie_reviews_section.dart](../../frontend/lib/features/reviews/widgets/movie_reviews_section.dart) · [reviews_test.dart](../../frontend/test/features/reviews/reviews_test.dart) · [reviews.spec.ts](../../backend/tests/functional/reviews.spec.ts) · [week2-reviews-http-checks.txt](../evidence/week2-reviews-http-checks.txt) · rama `feature/reviews` |
| 12 | Clasificación por género | Experiencia | _por asignar_ | 2 | ✅ | Catálogo organizado y filtrable por género | `GET /genres`, filtro `genre` en `GET /movies` · tabla `movie_genres` · [catalog_filters.dart](../../frontend/lib/features/movies/widgets/catalog_filters.dart) · [movies.spec.ts](../../backend/tests/functional/movies.spec.ts) |
| 13 | Sucursales de cine | Reservas | _por asignar_ | 5 | ✅ | Cines y ubicaciones simuladas | Tablas `cinemas` (3 en el seed), `rooms` (2D/3D/IMAX) y `seats` (estándar, VIP y accesibles) · `GET /cinemas?city=` con salas y `roomsCount`, `GET /cinemas/:id` con la capacidad de cada sala (404) · pantallas `/cines` (filtro por ciudad) y `/cines/:id` (salas): [cinemas_screen.dart](../../frontend/lib/features/cinemas/screens/cinemas_screen.dart), [cinema_detail_screen.dart](../../frontend/lib/features/cinemas/screens/cinema_detail_screen.dart) · [cinemas_test.dart](../../frontend/test/features/cinemas/cinemas_test.dart) · [cinemas.spec.ts](../../backend/tests/functional/cinemas.spec.ts) · [week2-cinemas-http-checks.txt](../evidence/week2-cinemas-http-checks.txt) · rama `feature/cinemas` |
| 14 | Horarios por fecha | Reservas | _por asignar_ | 5 | ✅ | Funciones de cada película filtradas por fecha | Tabla `showtimes` (4 funciones diarias por sala en el seed) · `GET /showtimes?movieId=&cinemaId=&date=` (día local, solo funciones futuras, con `seatsAvailable`; 422 sin película ni cine o con fecha pasada) y `GET /showtimes/:id` · botón «Ver funciones» del detalle → `/cartelera/:id/funciones` (agrupadas por cine) y sección «Funciones» en `/cines/:id` (agrupadas por película), con selector de 7 días: [movie_showtimes_screen.dart](../../frontend/lib/features/showtimes/screens/movie_showtimes_screen.dart), [showtimes_panel.dart](../../frontend/lib/features/showtimes/widgets/showtimes_panel.dart), [date_strip.dart](../../frontend/lib/features/showtimes/widgets/date_strip.dart) · [showtimes_test.dart](../../frontend/test/features/showtimes/showtimes_test.dart) · [showtimes.spec.ts](../../backend/tests/functional/showtimes.spec.ts) · [week2-showtimes-http-checks.txt](../evidence/week2-showtimes-http-checks.txt) · rama `feature/showtimes` |
| 15 | Selección y reserva de asientos | Reservas | _por asignar_ | 5 | ✅ | Elegir asientos y confirmar una reserva simulada sin duplicar lugares | Tablas `reservations` (código `MP-XXXXX`, total, `seat_labels`) y `reservation_seats` con `unique(showtime_id, seat_id)` · `GET /showtimes/:id/seats` (mapa con precio por tipo y estado) · `POST /reservations` en transacción con `FOR UPDATE` (409 que nombra el asiento, 422 si es de otra sala o son más de 8), `GET /reservations/me?scope=`, `GET /reservations/:id` (403 a otros) y `PATCH /reservations/:id/cancel` (libera los asientos; 409 si ya estaba cancelada) · test de doble reserva simultánea (201 + 409) · pantallas `/reservas/funcion/:id` (mapa con pantalla, pasillo, VIP y accesibles; resumen lateral o barra inferior; aviso si alguien ganó el asiento), `/reservas/:id` (boleto con código) y `/reservas` (próximas, pasadas y canceladas; cancelar con confirmación): [seat_selection_screen.dart](../../frontend/lib/features/reservations/screens/seat_selection_screen.dart), [seat_map_view.dart](../../frontend/lib/features/reservations/widgets/seat_map_view.dart), [reservation_detail_screen.dart](../../frontend/lib/features/reservations/screens/reservation_detail_screen.dart), [my_reservations_screen.dart](../../frontend/lib/features/reservations/screens/my_reservations_screen.dart) · [reservations_test.dart](../../frontend/test/features/reservations/reservations_test.dart) · [reservations.spec.ts](../../backend/tests/functional/reservations.spec.ts) · [week2-reservations-http-checks.txt](../evidence/week2-reservations-http-checks.txt) · [captura](../evidence/week2-reservations-seat-map-desktop.jpg) · rama `feature/reservations` |
| 16 | Notificaciones internas | Experiencia | Adriana | 6 | ✅ | Avisos de estrenos y eventos dentro de la app | Tabla `notifications` (`unique(user_id, type, ref_id)`) · se crean al publicar un evento o un próximo estreno, solo para quien tiene `notifyEvents`/`notifyReleases` activos (y se ocultan si los apaga), más recordatorios de reservas de las próximas 24 h · `GET /notifications`, `GET /notifications/unread-count`, `PATCH /notifications/:id/read` (403 a otros), `PATCH /notifications/read-all`, `DELETE /notifications/:id` · pantalla `/avisos` (Hoy y Anteriores, marcar leído, deslizar para borrar, tocar abre el enlace) y campana con contador: [features/notifications/](../../frontend/lib/features/notifications/) · [notifications_test.dart](../../frontend/test/features/notifications/notifications_test.dart) · [notifications.spec.ts](../../backend/tests/functional/notifications.spec.ts) · [week6-notifications-http-checks.txt](../evidence/week6-notifications-http-checks.txt) · rama `feature/notifications` |
| 17 | Panel administrativo | Integración | _por asignar_ | 5 | ✅ | Gestionar películas, eventos, funciones y salas con permisos de admin | API 🛡️ (401 sin token, 403 con rol user): CRUD de películas, géneros, cines, salas (mapa generado con VIP y accesibles), funciones (422 si se empalman) y eventos; usuarios (rol), reservas (cancelar) y reseñas; `GET /admin/stats` · borrar o mover lo que tiene reservas próximas = 409 · [admin_catalog.spec.ts](../../backend/tests/functional/admin_catalog.spec.ts), [admin_venues.spec.ts](../../backend/tests/functional/admin_venues.spec.ts), [admin_management.spec.ts](../../backend/tests/functional/admin_management.spec.ts) · [week5-admin-http-checks.txt](../evidence/week5-admin-http-checks.txt) · pantalla `/admin` (solo admins; layout propio tipo configuración de cuenta) con Resumen, Películas, Géneros, Eventos, Cines y salas, Funciones, Reservas, Usuarios y Reseñas: [features/admin/](../../frontend/lib/features/admin/) · [admin_panel_test.dart](../../frontend/test/features/admin/admin_panel_test.dart), [admin_crud_test.dart](../../frontend/test/features/admin/admin_crud_test.dart), [admin_people_test.dart](../../frontend/test/features/admin/admin_people_test.dart) · capturas: [resumen](../evidence/week5-admin-overview.jpg), [películas](../evidence/week5-admin-movies.jpg), [formulario](../evidence/week5-admin-movie-form.jpg), [editor de sala](../evidence/week5-admin-room-editor.jpg) · rama `feature/admin` |
| 18 | Protección y validación | Seguridad | _por asignar_ | 2–5 | 🟡 | Rutas protegidas, contraseñas con hash, permisos y validación de entradas | [auth_middleware.ts](../../backend/app/middleware/auth_middleware.ts) (401) · [role_middleware.ts](../../backend/app/middleware/role_middleware.ts) (403) · [validators](../../backend/app/validators/) (422) · rutas protegidas en [app_router.dart](../../frontend/lib/core/router/app_router.dart) · favoritos: 401 sin token y cada usuario solo ve los suyos ([week2-favorites-http-checks.txt](../evidence/week2-favorites-http-checks.txt)) · reseñas: 401 sin token, 403 al editar la de otro, 422 en rating ([week2-reviews-http-checks.txt](../evidence/week2-reviews-http-checks.txt)) · reservas: 401 sin token, 403 al ver o cancelar la de otro, 409 por asiento ocupado, 422 en asientos ([week2-reservations-http-checks.txt](../evidence/week2-reservations-http-checks.txt)) · login: 422 si `remember` no es booleano, tokens de 1 día sin «Recordarme» ([week2-login-http-checks.txt](../evidence/week2-login-http-checks.txt)) · admin: 401/403 en todas las escrituras, 422 por campo, 409 por dependencias, guardia de rol en `/admin` ([week5-admin-http-checks.txt](../evidence/week5-admin-http-checks.txt)) · Falta: capturas de pantalla para el expediente |
| 19 | Colaboración en GitHub | Entrega | _por asignar_ | 1–6 | ✅ | Ramas y commits que identifican a cada integrante | GitFlow en [CONTRIBUTING.md](../../CONTRIBUTING.md) · ramas `feature/*` · [plantilla de PR](../../.github/pull_request_template.md) · rama `feature/admin` con commits de Manuel · `feature/plus-qr` con commits de Michelle · `feature/notifications` con commits de Adriana |
| 20 | Documentación y evidencias | Entrega | Adriana | 1–6 | ✅ | Diagramas, documentación de API y BD, manual y evidencias | [diagrams/](../diagrams/) (arquitectura, [ER completo](../diagrams/er.md), [casos de uso](../diagrams/use-cases.md)) · [endpoints/](../endpoints/README.md) · [evidence/](../evidence/) · [manual de usuario](../manual/README.md) |

## 3. Pantallas mínimas

| Pantalla | Ruta en Flutter | Responsable | Estado |
|---|---|---|---|
| Bienvenida, login y registro | `/login`, `/registro` | _por asignar_ | ✅ bienvenida animada ([splash_gate.dart](../../frontend/lib/core/widgets/splash_gate.dart)) · login y registro interactivos |
| Inicio, cartelera, catálogo y búsqueda | `/cartelera` | _por asignar_ | ✅ |
| Detalle de película, estrenos y eventos | `/cartelera/:id`, `/estrenos`, `/eventos` | _por asignar_ | ✅ |
| Cines, salas y horarios | `/cines`, `/cines/:id`, `/cartelera/:id/funciones` | _por asignar_ | ✅ |
| Selección de asientos y confirmación de reserva | `/reservas/funcion/:id`, `/reservas/:id`, `/reservas` | _por asignar_ | ✅ |
| Favoritos, reseñas y perfil | `/favoritos`, `/resenas`, `/perfil` (+ reseñas y favorito en `/cartelera/:id`) | _por asignar_ | ✅ |
| Avisos | `/avisos` (+ campana con contador) | Adriana | ✅ [notifications_screen.dart](../../frontend/lib/features/notifications/screens/notifications_screen.dart) |
| Administración y pantalla del PLUS | `/admin`, `/admin/accesos`, `/plus`, `/plus/boleto/:id` | Michelle (PLUS) | ✅ `/admin` ([features/admin/](../../frontend/lib/features/admin/)) · `/plus`, `/plus/boleto/:id` y `/admin/accesos` ([features/plus/](../../frontend/lib/features/plus/)) |

Cada pantalla debe mostrar estados de **carga, vacío y error** (ver [async_view_test.dart](../../frontend/test/core/async_view_test.dart)).

## 4. Endpoints de referencia del documento

Detalle de validaciones y respuestas en [endpoints/README.md](../endpoints/README.md). Todas las rutas van bajo `/api/v1`.

| Método | Ruta | Estado | Método | Ruta | Estado |
|---|---|---|---|---|---|
| POST | `/auth/register` | ✅ | GET | `/events` | ✅ |
| POST | `/auth/login` | ✅ | POST | `/events` (admin) | ✅ |
| POST | `/auth/logout` | ✅ | GET | `/cinemas` | ✅ |
| GET | `/users/me` | ✅ | GET | `/showtimes` | ✅ |
| PATCH | `/users/me` | ✅ | GET | `/favorites` | ✅ |
| GET | `/movies` | ✅ | POST | `/favorites` | ✅ |
| GET | `/movies/upcoming` | ✅ | DELETE | `/favorites/:movieId` | ✅ |
| GET | `/movies/search?q=` | ✅ | POST | `/reviews` | ✅ |
| GET | `/movies/:id` | ✅ | POST | `/reservations` | ✅ |
| GET | `/genres` | ✅ | GET | `/reservations/me` | ✅ |

**Evidencia esperada por endpoint:** una respuesta correcta y al menos una de error (401/403/404/409/422) en `../evidence/semanaN-<tema>-http-checks.txt` o en la colección de Postman o Bruno.

## 5. Tablas de la base de datos

Diagrama en [diagrams/er.md](../diagrams/er.md) · migraciones en [backend/database/migrations/](../../backend/database/migrations/).

| Tabla sugerida | Estado | Tabla sugerida | Estado |
|---|---|---|---|
| `users` | ✅ | `cinemas` | ✅ |
| `movies` | ✅ | `rooms` | ✅ |
| `genres` | ✅ | `seats` | ✅ |
| `movie_genres` | ✅ | `showtimes` | ✅ |
| `favorites` | ✅ | `reservations` | ✅ |
| `reviews` | ✅ | `reservation_seats` | ✅ |
| `events` | ✅ | `notifications` | ✅ |

Tablas propias además de las sugeridas: `auth_access_tokens`, `user_preferences`, `user_favorite_genres`, `event_movies` y `ticket_scans` (PLUS) (todas ✅). Columnas agregadas: `users.avatar_url`, `users.last_login_at`, `movies.trailer_url`, `reservations.checked_in_at` y `reservations.checked_in_by` (PLUS).

## 6. Consultas que se deben demostrar

| Consulta | Estado | Dónde se ve |
|---|---|---|
| Búsqueda parcial por título | ✅ | `GET /movies?q=` · [movies.spec.ts](../../backend/tests/functional/movies.spec.ts) |
| Filtro por género y por fecha | ✅ | `GET /movies?genre=&year=`, `GET /events?from=&to=` |
| Ordenamiento por popularidad, estreno o calificación | ✅ | `sort` (`popular`, `release`, `rating`, `relevance`) en `/movies` y `/movies/search`; `popular` cuenta favoritos con `withCount` · [movies.spec.ts](../../backend/tests/functional/movies.spec.ts), [favorites.spec.ts](../../backend/tests/functional/favorites.spec.ts) |
| Paginación | ✅ | `page`, `perPage` en `/movies` y `/events` (respuesta `{ meta, data }`) |
| Favoritos por usuario | ✅ | `GET /favorites` (join con el pivote, el más reciente primero) · [favorites.spec.ts](../../backend/tests/functional/favorites.spec.ts) |
| Reseñas con joins | ✅ | `GET /reviews` precarga `user` y `movie` (sin email) · `GET /movies/:id` con `withCount` y `withAggregate` (avg) · [reviews.spec.ts](../../backend/tests/functional/reviews.spec.ts) |
| Funciones disponibles | ✅ | `GET /showtimes` (rango UTC del día local, `starts_at >= ahora`, `whereHas('room')` por cine) con `seatsAvailable` por subconsulta · [showtimes.spec.ts](../../backend/tests/functional/showtimes.spec.ts) |
| Disponibilidad de asientos | ✅ | `GET /showtimes/:id/seats` (asientos de la sala contra `reservation_seats` de la función) y `seatsAvailable` por subconsulta en `GET /showtimes` · [reservations.spec.ts](../../backend/tests/functional/reservations.spec.ts) |
| Estadísticas para administración | ✅ | `GET /admin/stats`: conteos, funciones y reservas de hoy, ocupación de 7 días, ventas por día y películas más vendidas (sumas y `GROUP BY`) · [admin_stats_service.ts](../../backend/app/services/admin_stats_service.ts) · [admin_management.spec.ts](../../backend/tests/functional/admin_management.spec.ts) |
| Transacción contra doble reserva | ✅ | `ReservationService.create`: `db.transaction` + `forUpdate()` sobre la función + `unique(showtime_id, seat_id)` de respaldo · tests: 409 secuencial y dos reservas simultáneas del mismo asiento (una 201, otra 409) en [reservations.spec.ts](../../backend/tests/functional/reservations.spec.ts) |

## 7. Seguridad y colaboración

| Punto | Estado | Evidencia |
|---|---|---|
| Autenticación por token | ✅ | guard `access_tokens` · [auth.spec.ts](../../backend/tests/functional/auth.spec.ts) |
| Autorización de administrador | ✅ | `middleware.role` → 403 · [week2-events-http-checks.txt](../evidence/week2-events-http-checks.txt) |
| Sesión recordada o temporal | ✅ | `remember` en `POST /auth/login` (30 días / 1 día) · sin «Recordarme» el token no se guarda en el dispositivo ([token_storage.dart](../../frontend/lib/core/api/token_storage.dart), [login_screen_test.dart](../../frontend/test/features/auth/login_screen_test.dart)) |
| Contraseñas con hash | ✅ | modelo `User` con hash de AdonisJS · cambio de contraseña en [profile.spec.ts](../../backend/tests/functional/profile.spec.ts) |
| Validación VineJS (correo, contraseñas, IDs, fechas, calificaciones, asientos) | ✅ | [validators](../../backend/app/validators/) · calificaciones en [review.ts](../../backend/app/validators/review.ts) (entero 1–5, comentario 3–1000) · asientos en [reservation.ts](../../backend/app/validators/reservation.ts) (1–8 ids distintos; la sala se valida en el servicio) |
| Errores consistentes (`{ message, errors[] }`) | ✅ | `backend/app/exceptions/handler.ts` · [endpoints/README.md](../endpoints/README.md#formato-de-error) |
| Secretos fuera del repo | ✅ | [backend/.env.example](../../backend/.env.example) sin claves · `.env` en `.gitignore` |
| Ramas y contribuciones identificables | ✅ | [CONTRIBUTING.md](../../CONTRIBUTING.md) · ramas y PRs propios de cada integrante (`feature/admin`, `feature/plus-qr`, `feature/notifications`, …) |

## 8. PLUS exclusivo

| Punto | Estado | Responsable | Evidencia esperada |
|---|---|---|---|
| PLUS asignado por el docente | ✅ | Michelle | **Boleto digital con QR** en el [README raíz](../../README.md#plus-asignado) · propuesta en [plus/](../plus/README.md) |
| Funcionalidad completa (5 pts) | ✅ | Michelle | QR firmado por reserva, cartera sin conexión con brillo al máximo, validación en la entrada con cámara o código, uso único, asistencia y bitácora · pantallas `/plus`, `/plus/boleto/:id` y `/admin/accesos` |
| Integración frontend/backend (4 pts) | ✅ | Michelle | 6 endpoints propios documentados en [endpoints/](../endpoints/README.md#plus--boleto-digital-con-qr) · [week6-plus-http-checks.txt](../evidence/week6-plus-http-checks.txt) |
| Complejidad técnica (3 pts) | ✅ | Michelle | HMAC-SHA256 con comparación de tiempo constante, ventana de acceso, transacción con `FOR UPDATE` (dos lecturas simultáneas: 200 + 409), tabla `ticket_scans`, 200/401/403/404/409/422 · [ticket_qr_service.ts](../../backend/app/services/ticket_qr_service.ts) |
| Experiencia de usuario (2 pts) | ✅ | Michelle | Estados de carga, vacío, error y sin conexión; tarjeta de resultado por color; anti-rebote del escáner · capturas: [boletos](../evidence/week6-plus-wallet.jpg), [QR](../evidence/week6-plus-qr.jpg), [validar entrada](../evidence/week6-plus-door.jpg), [accesos](../evidence/week6-plus-access.jpg) |
| Demostración y explicación (1 pt) | ✅ | Michelle | 11 tests Japa ([plus_tickets.spec.ts](../../backend/tests/functional/plus_tickets.spec.ts)), tests Flutter ([test/features/plus/](../../frontend/test/features/plus/)) y [guion de la demo](../plus/README.md#guion-de-la-demostración-5-min) |

Un cambio cosmético, una pantalla decorativa o un requisito obligatorio con otro nombre **no cuenta** como PLUS.

## 9. Rúbrica y qué la cubre

| Criterio | Peso | Se cubre con |
|---|---|---|
| Identidad y UX/UI | 10% | Req. 1 · pantallas mínimas · prototipos |
| Frontend Flutter | 15% | Req. 2, 4–15 · tests de `frontend/test/` |
| Backend AdonisJS 6 | 15% | Req. 3, 17 · migraciones · controladores |
| HTTP, middleware, validación y consultas | 15% | Req. 3, 18 · [consultas](#6-consultas-que-se-deben-demostrar) · evidencias HTTP |
| Películas, estrenos y eventos | 15% | Req. 4, 5, 6, 9, 12 |
| PLUS exclusivo e innovación | 15% | [Sección 8](#8-plus-exclusivo) |
| GitHub, pruebas y documentación | 10% | Req. 19, 20 · tests Japa y Flutter |
| Presentación y defensa individual | 5% | [Sección 10](#10-entrega-final-y-presentación) |

## 10. Entrega final y presentación

| Entregable | Responsable | Estado | Evidencia |
|---|---|---|---|
| Enlace al repositorio de GitHub y código completo | _por asignar_ | 🟡 | Repo privado · falta dar acceso al docente |
| Configuración de ejemplo sin credenciales | _por asignar_ | ✅ | [backend/.env.example](../../backend/.env.example) |
| Migraciones, datos de prueba y diagrama ER | _por asignar_ | 🟡 | [migrations](../../backend/database/migrations/) · seeders · [er.md](../diagrams/er.md) |
| Endpoints documentados y evidencias HTTP | _por asignar_ | 🟡 | [endpoints/](../endpoints/README.md) · [evidence/](../evidence/) |
| Capturas de validadores y middleware | _por asignar_ | 🟡 | 422, 401 y 403 en los `week2-*-http-checks.txt` |
| Demostración del PLUS y resultados de pruebas | Michelle | 🟡 | [guion](../plus/README.md#guion-de-la-demostración-5-min) · tests del PLUS · falta ensayar la demo |
| Historial de commits individuales y guía de instalación | _por asignar_ | ✅ | [README raíz](../../README.md#instalación-paso-a-paso) · commits de los cuatro integrantes · [manual de usuario](../manual/README.md) |
| Presentación final y defensa individual | _por asignar_ | ⬜ | — |

**Presentación de 20 minutos**

| Minutos | Bloque | Responsable | Listo |
|---|---|---|---|
| 3 | Equipo, identidad y problema | _por asignar_ | ⬜ |
| 5 | Funciones principales de MOVIES APP | _por asignar_ | ⬜ |
| 4 | Flutter, AdonisJS, endpoints, validadores y base de datos | _por asignar_ | ⬜ |
| 5 | PLUS exclusivo y casos de uso | Michelle | ⬜ |
| 3 | Preguntas y defensa técnica individual | Todos | ⬜ |

## Bitácora semanal

| Semana | Qué se entregó | Commits / ramas | Evidencia agregada |
|---|---|---|---|
| 1 | Estructura del repo, tema Mira+, cartelera y detalle conectados a la API, `/health`, migraciones base | `f3ce335` (`main`) | [week1-http-checks.txt](../evidence/week1-http-checks.txt), capturas `week1-*.jpg` |
| 2 | Auth, perfil y preferencias, estrenos con tráiler y cuenta regresiva, eventos con CRUD de admin · adelanto de la semana 4: búsqueda, favoritos y reseñas | `403bfbb` `feature/auth` · `16058d1` `feature/profile` · `0b64e98` `feature/movies-upcoming` · `532b1f0` `feature/events` · `feature/movies-search` · `feature/favorites` · `feature/reviews` · adelanto de la semana 5: `feature/cinemas` · `feature/showtimes` · `feature/reservations` · login interactivo con Recordarme y último acceso: `feature/login` | `week2-auth`, `week2-login`, `week2-profile`, `week2-upcoming`, `week2-events`, `week2-search`, `week2-favorites`, `week2-reviews`, `week2-cinemas`, `week2-showtimes`, `week2-reservations` (`-http-checks.txt`), capturas `week2-showtimes-movie-desktop.jpg`, `week2-reservations-seat-map-desktop.jpg`, `week2-login-desktop.jpg` y `week2-login-success-desktop.jpg` |
| 3 | | | |
| 4 | | | |
| 5 | Panel de administración completo (req. 17): API 🛡️ de catálogo, cines, salas, funciones, usuarios, reservas, reseñas y estadísticas; pantalla `/admin` con layout propio | `feature/admin` (`2ede89d`, `a99ed5e`, `6420486`, `e3c473d`, `86268f4`) | `week5-admin-http-checks.txt`, capturas `week5-admin-*.jpg` |
| 6 | PLUS: boleto digital con QR (API con firma HMAC y check-in, cartera sin conexión, escáner y bitácora) · Avisos (req. 16) con campana, casos de uso y manual de usuario | `feature/plus-qr` (Michelle) · `feature/notifications` (Adriana) | `week6-plus-http-checks.txt`, capturas `week6-plus-*.jpg`, `week6-notifications-http-checks.txt` |
