# Contexto actual del repo — Mira+

> Documento vivo. Actualízalo al cerrar cada tarea o semana (estado, decisiones, siguientes pasos).

**Última actualización:** 2026-12-06 · **Semana:** 2 (ramas `feature/auth` → `feature/profile`)

## Qué es
Mira+ es nuestra implementación de **MOVIES APP** (Parcial III, UTD): app Flutter + API AdonisJS 6 + MySQL, comunicándose de verdad. No se permiten UI estáticas, JSON fijos ni consumir APIs externas desde Flutter.

## Estado actual
| Área | Estado |
|---|---|
| Repo / GitFlow | `main` + `develop` en GitHub (privado). PR template y CONTRIBUTING |
| DB | MySQL 8.4 vía `docker-compose.yml` (raíz) |
| Backend | `/api/v1/health`, `/movies` (q, genre, year, upcoming, paginado), `/movies/:id`, `/genres`, `/auth/register`, `/auth/login`, `/auth/logout` 🔒, `/auth/me` 🔒, `/users/me` (GET, PATCH) 🔒, `/users/me/preferences` (PUT) 🔒, `/users/me/password` (PATCH) 🔒. Error handler unificado, `role` middleware listo (aún sin ruta admin). 23 tests Japa |
| Migraciones | users (con role y avatar_url), auth_access_tokens, genres, movies, movie_genres, user_preferences, user_favorite_genres |
| Seeders | admin/user de prueba (con preferencias por defecto), 6 géneros, 8 películas |
| Frontend | Tema Mira+, ApiClient (Dio), shell tipo "Movies Lab" (sidebar ≥ 900 px · chips en celular), Cartelera y Detalle consumiendo la API, indicador `/health`. Login, Registro, sesión global (`SessionViewModel`), rutas protegidas. Perfil: editar nombre, géneros favoritos, clasificación, idioma, avisos, cambio de contraseña y cerrar sesión. 27 tests |
| Otros módulos | Rutas con `ComingSoonScreen` (Estrenos, Eventos, Favoritos, Reseñas, Reservas, Avisos, Admin, PLUS) |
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
- **Tests de Japa:** las cuentas que crean usan el dominio `@auth.test` o `@profile.test` y se borran en el teardown. En MySQL 8 no usar `whereLike` de Lucid (agrega `COLLATE utf8_bin`, inválido con utf8mb4); usar `where(col, 'like', …)`.

## Consignas base (estado)
| # | Consigna | Estado |
|---|---|---|
| 1 | Identidad: nombre, logo, colores, tipografía | ✅ |
| 2 | Flutter conectado a AdonisJS 6 | ✅ |
| 3 | REST: routes, requests, middleware, validators, controllers, queries | 🟡 falta una ruta con `role` (admin de eventos) |
| 4 | Cartelera: póster, clasificación, sinopsis, detalles | ✅ (ajuste: pedir `upcoming=false`) |
| 5 | Estrenos: fechas, trailers, cuenta regresiva | 🟡 backend filtra `upcoming`; faltan `trailer_url`, pantalla y countdown |
| 6 | Eventos: festivales, premieres, maratones, funciones especiales | ⬜ |
| 7 | Registro, login y logout | ✅ (rama `feature/auth`) |
| 8 | Perfil y preferencias | ✅ (rama `feature/profile`) |

## Siguientes pasos sugeridos (semana 2)
1. `feature/movies-upcoming`: columna `trailer_url`, pantalla de Estrenos, countdown y botón de trailer (`url_launcher`).
2. `feature/events`: tablas `cinemas`, `events` (tipo `festival | premiere | marathon | special_screening`), `event_movies`; CRUD admin con `role`.
3. Usar las preferencias en la app (p. ej. resaltar géneros favoritos en Cartelera; filtrar avisos según `notifyReleases`/`notifyEvents` cuando exista Avisos).
4. Prototipos en Figma y casos de uso → `documentation/diagrams/`.

## Avisos del entorno
- Windows: `flutter run -d windows` requiere activar el **Modo desarrollador** (symlinks de plugins).
- `flutter build web --release` tardó ~33 min la primera vez en esta máquina.
- `main` y `develop` **no comparten historia** (develop quedó de antes de un rewrite; existe la rama `backup-before-rewrite`). `feature/auth` salió de `main` y `feature/profile` de `feature/auth`. Antes de abrir PRs a `develop` hay que realinearlo con `main`.

Ver también: [architecture.md](architecture.md) · [design-tokens.md](design-tokens.md) · [conventions.md](conventions.md)
