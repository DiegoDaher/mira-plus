# Contexto actual del repo — Mira+

> Documento vivo. Actualízalo al cerrar cada tarea o semana (estado, decisiones, siguientes pasos).

**Última actualización:** 2026-12-08 · **Semana:** 2 (ramas `feature/auth` → `feature/profile` → `feature/movies-upcoming` → `feature/events` → `docs/checklist` → `feature/movies-search` → `feature/favorites` → `feature/reviews` → `feature/cinemas` → `feature/showtimes` → `feature/reservations`)

## Qué es
Mira+ es nuestra implementación de **MOVIES APP** (Parcial III, UTD): app Flutter + API AdonisJS 6 + MySQL, comunicándose de verdad. No se permiten UI estáticas, JSON fijos ni consumir APIs externas desde Flutter.

## Estado actual
| Área | Estado |
|---|---|
| Repo / GitFlow | `main` + `develop` en GitHub (privado). PR template y CONTRIBUTING |
| DB | MySQL 8.4 vía `docker-compose.yml` (raíz) |
| Backend | `/api/v1/health`, `/movies` (q, genre, year, upcoming, sort, paginado), `/movies/upcoming`, `/movies/search` (q obligatorio, relevancia), `/movies/:id`, `/genres`, `/auth/register`, `/auth/login`, `/auth/logout` 🔒, `/auth/me` 🔒, `/users/me` (GET, PATCH) 🔒, `/users/me/preferences` (PUT) 🔒, `/users/me/password` (PATCH) 🔒, `/cinemas` (`city`, con salas), `/cinemas/:id` (capacidad por sala), `/showtimes` (`movieId`/`cinemaId` + `date` local), `/showtimes/:id`, `/showtimes/:id/seats`, `POST /reservations` 🔒, `GET /reservations/me` 🔒, `GET /reservations/:id` 🔒, `PATCH /reservations/:id/cancel` 🔒, `/events`, `/events/:id`, `POST/PATCH/DELETE /events` 🛡️ (admin con `role`), `GET/POST /favorites` 🔒, `DELETE /favorites/:movieId` 🔒, `GET /reviews`, `POST /reviews` 🔒, `PATCH/DELETE /reviews/:id` 🔒 (autor; admin también borra). Error handler unificado (409 incluido, con `errors[]` propios). 72 tests Japa |
| Migraciones | users (con role y avatar_url), auth_access_tokens, genres, movies (con trailer_url), movie_genres, user_preferences, user_favorite_genres, cinemas, events, event_movies, favorites, reviews, rooms, seats, showtimes, reservations, reservation_seats |
| Seeders | admin/user de prueba (con preferencias por defecto), 6 géneros, 8 películas en cartelera + 5 reestrenos próximos (fechas relativas al día del seed, con trailer), 3 cines y 5 eventos (uno de cada tipo, fechas relativas), 2 favoritos de `user@` (Coco y Dune), 6 reseñas de `user@` y `admin@`, 7 salas (2–3 por cine, 2D/3D/IMAX) con filas A–H de asientos, 4 funciones diarias por sala de hoy a +6 días (fechas relativas: **vuelve a correr el seed** cuando pase la semana; solo agrega las que faltan), 3 reservas de ejemplo (`user@`: E6–E7 mañana y D4–D5 ayer; `admin@`: F5–F8 en la misma función) |
| Frontend | Tema Mira+, ApiClient (Dio), shell tipo "Movies Lab" (sidebar ≥ 900 px · chips en celular), Cartelera y Detalle consumiendo la API (la Cartelera busca con `/movies/search` al escribir, ordena y tiene "Limpiar filtros"), indicador `/health`. Login, Registro, sesión global (`SessionViewModel`), rutas protegidas. Perfil: editar nombre, géneros favoritos, clasificación, idioma, avisos, cambio de contraseña y cerrar sesión. Estrenos: siguiente estreno destacado, lista, fecha, cuenta regresiva en vivo y botón de trailer; el detalle también los muestra. Eventos: filtro por tipo, tarjetas con fecha, sede y precio; detalle con cuenta regresiva y programa en orden (enlaza a cada película). Favoritos: corazón en Cartelera y detalle, pantalla `/favoritos` con deshacer. Reseñas: feed público `/resenas` (filtro por película, cargar más, borrar las propias) y sección en el detalle con promedio, formulario de estrellas y comentario, editar y eliminar. Cines: `/cines` (tarjetas con dirección, salas y formatos; filtro por ciudad si hay más de una) y `/cines/:id` (salas con capacidad, VIP y accesibles, y sus funciones por día). Funciones: botón «Ver funciones» del detalle → `/cartelera/:id/funciones` (o `/estrenos/:id/funciones`), selector de 7 días y tarjetas por cine con la hora, sala, formato, idioma, lugares y precio; tocar una hora lleva a `/reservas/funcion/:id`. Reservas: mapa de la sala (pantalla, pasillo, filas rotuladas, VIP con borde de acento, accesibles con ícono, ocupados con ✕), resumen lateral en escritorio o barra inferior en celular, aviso si otro usuario gana el asiento (409), boleto `/reservas/:id` con código y «Mis reservas» `/reservas` (próximas / pasadas y canceladas, cancelar con confirmación). 118 tests (incluye prueba de humo de pantallas a 390 y 1280 px) |
| Otros módulos | Rutas con `ComingSoonScreen` (Avisos, Admin, PLUS) |
| Pendiente de la semana 1 | Prototipos en Figma, casos de uso, nombres e integrantes del equipo, PLUS asignado |

## Decisiones tomadas
- **AdonisJS 6** (create-adonisjs@2.4.1). El `create-adonisjs` más reciente genera v7 y pide Node 24, y el proyecto exige v6.
- **MySQL en Docker** (`mysql:8.4`). `allowPublicKeyRetrieval` está activo solo fuera de producción (caching_sha2_password sin SSL).
- **Auth:** guard `access_tokens`. El rol vive en `users.role` (`user` | `admin`) y `middleware.role({ roles: ['admin'] })` responde 403.
- **Formato de error único:** `{ message, errors[] }` desde `app/exceptions/handler.ts`.
- **Respuestas:** las listas paginadas devuelven `{ meta, data }`, el detalle `{ data }`, y las claves JSON van en camelCase (serialización de Lucid).
- **Flutter 3.50** usa el paquete `material_ui` (`import 'package:material_ui/material_ui.dart'`) en vez de `flutter/material.dart`.
- **Estado:** `provider` + `ChangeNotifier` (MVVM). **Router:** `go_router` con ShellRoute.
- **Fuentes variables** Sora, Inter y JetBrains Mono en `frontend/assets/fonts` (OFL). Los pesos se fijan con `fontVariations`.
- **Posters:** URLs de imagen guardadas en nuestra DB (seed), no una API externa.
- **Película destacada:** la primera de la cartelera que no sea `isUpcoming`.
- **Auth API:** `POST /auth/register|login` devuelven `{ data: { user, token: { type: 'bearer', value } } }`. Tokens de 30 días; `logout` revoca solo el token de la petición. Credenciales inválidas = **401** (antes 400). Email duplicado = **422** (regla `unique` de VineJS, campo `email`).
- **`auth` middleware** sin `redirectTo`: la API nunca redirige, responde 401 JSON por el handler.
- **Sesión en Flutter:** `SessionViewModel` (estados `unknown | guest | authenticated`) se crea en `app.dart`, llama `restore()` (`GET /auth/me`) al arrancar y es el `refreshListenable` del router. `sessionRedirect()` en `app_router.dart` protege `/perfil`, `/favoritos`, `/reservas`, `/avisos`, `/admin` (manda a `/login?from=…`) y saca de `/login`/`/registro` a quien ya tiene sesión.
- **Preferencias:** tabla `user_preferences` (1 a 1 con `users`, `user_id` es la PK) y pivote `user_favorite_genres`. `GET /users/me` las devuelve anidadas en `preferences` (con `favoriteGenres`). Se crean al registrarse, en el seeder y, para cuentas viejas, con `firstOrCreate` al leerlas. `PUT /users/me/preferences` es parcial: lo omitido no cambia; `favoriteGenreIds` reemplaza la lista (`sync`).
- **Clasificaciones:** las mexicanas (`AA, A, B, B15, C, D`), en `CLASSIFICATIONS` de `app/models/user_preference.ts` y en `profileClassifications` de Flutter.
- **Cambio de contraseña:** valida la actual (422 en `currentPassword`) y revoca todos los tokens menos el de la petición.
- **Flutter:** `ApiClient` ganó `put()`. `ProfileViewModel` edita un `draft` de preferencias (botón Guardar solo si hay cambios) y avisa a `SessionViewModel.updateUser` cuando cambia el nombre.
- **Estrenos:** `upcoming=true` = `is_upcoming` y `release_date >= hoy`, orden ascendente; `upcoming=false` = solo `is_upcoming = false` (la Cartelera ya lo pide así). Las fechas de los estrenos del seed se calculan con `inDays(n)` al correr `db:seed`: **vuelve a correr el seed** si los estrenos ya pasaron.
- **Trailers:** `movies.trailer_url` guarda un enlace de YouTube en nuestra DB (verificado que existe). Flutter solo lo abre con `url_launcher` (`LaunchMode.externalApplication`); no consume ninguna API externa. Android declara el intent `VIEW https` en `<queries>`.
- **Cuenta regresiva:** `ReleaseCountdown` (Timer de 1 s, reloj inyectable para tests) y `CountdownParts.of()` puro. Fechas en español con `DateFormatEs` (`core/utils/date_format.dart`), sin el paquete `intl`.
- **Eventos:** `type` es enum (`festival | premiere | marathon | special_screening`); `event_movies.position` guarda el orden (el orden de `movieIds` al crear/editar). La lista por defecto oculta eventos terminados (`COALESCE(ends_at, starts_at) >= ahora`). El slug se genera del título y se le agrega `-2`, `-3`… si ya existe. `endsAt > startsAt` se valida en `event_service` (la regla `afterField` de VineJS no compara fechas ISO).
- **Fechas y zonas:** la API guarda y responde en **UTC** (`TZ=UTC`); el seeder calcula las horas en `America/Mexico_City` y las convierte a UTC. Flutter las pasa a hora local con `toLocal()`.
- **Admin:** el CRUD de eventos solo existe en la API (demuestra `role` → 403). La pantalla de Administración en Flutter sigue pendiente (semana 5).
- **UI:** secciones con `ListTile`/`SwitchListTile` deben ir sobre `Material`, no sobre un `Container` con color (lo detectó la prueba de humo).
- **Búsqueda (req. 9):** `GET /movies/search` usa el mismo `MovieQuery.filtered` que `/movies`, con `q` obligatorio y `sort=relevance` por defecto (`CASE WHEN title LIKE 'q%'` primero). `sort` (`MOVIE_SORTS` en `queries/movie_query.ts`) vale en ambas rutas; con `upcoming=true` se ignora (siempre por fecha ascendente). En Flutter, `CatalogViewModel.load()` llama a `searchMovies` si hay texto y a `fetchMovies` si no; `clearFilters()` sube `filtersVersion`, que la pantalla usa como `key` de `CatalogFilters` para reiniciar los campos (no hay controllers).
- **409:** `app/exceptions/conflict_exception.ts` (`throw new ConflictException('…')`) sale como `{ message, errors: [] }` con 409. Además, el handler convierte `ER_DUP_ENTRY` en 409 por si dos peticiones simultáneas pasan la verificación previa. Úsalo también para reservas.
- **404 propio:** cuando no hay fila de Lucid que buscar, `throw new Exception('mensaje', { status: 404 })` (de `@adonisjs/core/exceptions`); el handler respeta `status` y `message`.
- **`existsIn(table)`** vive en `app/validators/helpers.ts` (lo usan eventos y favoritos).
- **Favoritos:** sin modelo propio; `User.favoriteMovies` y `Movie.favoritedBy` son `manyToMany` sobre el pivote `favorites` (PK compuesta, solo `created_at`). `Movie.serializeExtras()` expone `favoritesCount` (con `sort=popular`) y `favoritedAt` (en `GET /favorites`). En Flutter, `FavoritesViewModel` es **global** (`app.dart`): escucha a `SessionViewModel`, carga al iniciar sesión, limpia al cerrarla y hace `toggle` optimista con rollback (409 al agregar y 404 al quitar cuentan como éxito). Todos los corazones pasan por `toggleFavorite()` de `features/favorites/widgets/favorite_actions.dart` (a un invitado le ofrece "Iniciar sesión" con `from`).
- **Reseñas:** una por usuario y película (`unique` + `ConflictException`). `GET /reviews` es público y precarga solo columnas públicas del autor (`id, full_name, avatar_url`): **no agregues `email`**. `GET /movies/:id` trae `reviewsCount`/`reviewsAvg` con `withCount`/`withAggregate` (`Movie.serializeExtras`); `movies.rating` sigue siendo la calificación de la crítica (/10) y no se toca. Editar = solo el autor (403); borrar = autor o admin. En Flutter, el detalle (`_movieDetail()` en `app_router.dart`) registra `MovieDetailViewModel` y `MovieReviewsViewModel`; este llama `onChanged` → `MovieDetailViewModel.refresh()` (relectura sin spinner) para actualizar el promedio. `/resenas` es pública; para escribir se va al detalle.
- **`AsyncView`** acepta `emptyAction` (botón bajo el mensaje vacío).
- **Cines y salas (req. 13):** `rooms.format` (`2D | 3D | IMAX`) vive en la sala, no en la función. `seats.type` (`standard | vip | accessible`); el sobrecargo por tipo va en `SEAT_SURCHARGE` de `models/seat.ts`. El seeder `08_room_seat_seeder` no toca los asientos de una sala que ya tiene. `GET /cinemas/:id` usa tres `withCount('seats')` con alias (`seats_count`, `vip_count`, `accessible_count`) que `Room.serializeExtras` expone como `seatsCount`, `vipSeats`, `accessibleSeats`. En Flutter, `Cinema` y `Room` viven en `features/cinemas/models/cinema.dart` (`cinema_event.dart` re-exporta `Cinema`); `SelectChip` (`core/widgets/select_chip.dart`) es el chip de filtro reutilizable.
- **Funciones (req. 14):** `starts_at` en UTC; `?date=YYYY-MM-DD` es un día en `America/Mexico_City` (`CINEMA_ZONE` en `models/showtime.ts`) y la query lo convierte a un rango UTC con Luxon. Las reglas `afterOrEqual`/`beforeOrEqual` de VineJS reciben callbacks con el día local (no `'today'`, que sería el día UTC). Solo se listan funciones con `starts_at >= ahora`. `seatsAvailable` = asientos de la sala − ocupados (`ShowtimeQuery.seatsTakenSql`). `endsAt` es un `@computed` (inicio + duración de la película). En Flutter, `ShowtimesViewModel` trabaja en modo película (agrupa por cine) o cine (agrupa por película), con reloj inyectable; `DateFormatEs` ganó `weekdayShort` e `isoDay`; `formatMxn` en `showtimes/models/showtime.dart`. El botón «Ver funciones» se desactiva en estrenos que aún no salen.
- **Reservas (req. 15):** `ReservationService.create` corre en `db.transaction`: `forUpdate()` sobre la función (serializa las reservas de una misma función), valida que no haya empezado y que los asientos sean de su sala (422), revisa los ocupados (409 con los asientos en `errors[]`) e inserta; `unique(showtime_id, seat_id)` queda de respaldo (`ER_DUP_ENTRY` → 409). El precio de cada asiento es `showtime.price + SEAT_SURCHARGE[type]` y el total se calcula en el servidor. Código `MP-` + 5 caracteres sin 0/O/1/I (`node:crypto`). Cancelar borra los `reservation_seats` (libera los lugares) y guarda `status = cancelled`; `seat_labels` conserva «F7, F8». `ConflictException` acepta `details` que el handler manda en `errors[]`. En Flutter, `/reservas`, `/reservas/funcion/:id` y `/reservas/:id` son rutas **hermanas** (no hijas): una ruta hija dejaba la lista viva debajo y «Mis reservas» salía desactualizada después de reservar. `SeatSelectionViewModel.confirm()` ante un 409 relee el mapa y quita de la selección solo los asientos perdidos.
- **Fakes de servicios en tests:** si un fake solo necesita uno o dos métodos, usa `extends Fake implements XService` (de `flutter_test`) para no romperlo cada vez que el servicio crece.
- **Tests de Japa:** las cuentas que crean usan el dominio `@auth.test` o `@profile.test` y se borran en el teardown. En MySQL 8 no usar `whereLike` de Lucid (agrega `COLLATE utf8_bin`, inválido con utf8mb4); usar `where(col, 'like', …)`.

## Consignas base (estado)
> El avance completo de los 20 requisitos, por semana, con responsable y evidencia, está en [documentation/checklist/](../documentation/checklist/README.md). Actualízalo en el mismo PR que cierra cada requisito; esta tabla es solo un resumen.

| # | Consigna | Estado |
|---|---|---|
| 1 | Identidad: nombre, logo, colores, tipografía | ✅ |
| 2 | Flutter conectado a AdonisJS 6 | ✅ |
| 3 | REST: routes, requests, middleware, validators, controllers, queries | ✅ (`auth` en perfil, `role` en el CRUD de eventos) |
| 4 | Cartelera: póster, clasificación, sinopsis, detalles | ✅ |
| 5 | Estrenos: fechas, trailers, cuenta regresiva | ✅ (rama `feature/movies-upcoming`) |
| 6 | Eventos: festivales, premieres, maratones, funciones especiales | ✅ (rama `feature/events`) |
| 7 | Registro, login y logout | ✅ (rama `feature/auth`) |
| 8 | Perfil y preferencias | ✅ (rama `feature/profile`) |
| 9 | Búsqueda por título (parcial), año y género | ✅ (rama `feature/movies-search`) |
| 10 | Favoritos por usuario | ✅ (rama `feature/favorites`) |
| 11 | Reseñas y calificaciones (1–5) | ✅ (rama `feature/reviews`) |
| 13 | Sucursales de cine (cines y salas) | ✅ (rama `feature/cinemas`) |
| 14 | Horarios por fecha | ✅ (rama `feature/showtimes`) |
| 15 | Selección y reserva de asientos | ✅ (rama `feature/reservations`) |

## Siguientes pasos sugeridos (semana 2)
1. Abrir y revisar los PRs: `feature/auth` → `develop`, y luego las demás en orden (cada una sale de la anterior): `auth` → `profile` → `movies-upcoming` → `events` → `docs/checklist` → `movies-search` → `favorites` → `reviews`. Fusionar con **"Create a merge commit"** (no squash/rebase) para que cada PR siguiente muestre solo su propio commit.
2. Tras fusionar `favorites`, `reviews` y `cinemas`: `node ace migration:run && node ace db:seed` (tablas `favorites`, `reviews`, `rooms`, `seats`, `showtimes`, `reservations`, `reservation_seats`; seeders 06–10).
3. Pantalla de Administración en Flutter para crear/editar eventos (la API ya existe).
4. Usar las preferencias en la app (p. ej. resaltar géneros favoritos en Cartelera; filtrar avisos según `notifyReleases`/`notifyEvents` cuando exista Avisos).
5. Prototipos en Figma y casos de uso → `documentation/diagrams/`.
6. Asignar responsables en [documentation/checklist/](../documentation/checklist/README.md) (todas las filas están en `_por asignar_`).

## Avisos del entorno
- Windows: `flutter run -d windows` requiere activar el **Modo desarrollador** (symlinks de plugins).
- `flutter build web --release` tardó ~33 min la primera vez en esta máquina.
- `develop` y `main` ya comparten historia: el merge `301c43f` (en `origin/develop`) une ambas; el contenido de `develop` quedó igual a `main`. El 2026-12-06 se reescribió la historia de `develop` y las `feature/*` (force push) para quitar el trailer `Co-Authored-By` del commit inicial; ese commit quedó idéntico a `f3ce335` de `main`, así que ahora hay una sola raíz compartida. Los hashes anteriores (`7116a25`, `bb409a2`, …) ya no existen en el remoto. Las ramas `feature/auth` → `feature/profile` → `feature/movies-upcoming` → `feature/events` salen de ese commit, encadenadas, y están en GitHub.
- `flutter pub add` avisa que falta el **Modo desarrollador** de Windows; las dependencias sí se instalan.

Ver también: [architecture.md](architecture.md) · [design-tokens.md](design-tokens.md) · [conventions.md](conventions.md)
