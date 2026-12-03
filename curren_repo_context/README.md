# Contexto actual del repo — Mira+

> Documento vivo. Actualízalo al cerrar cada tarea o semana (estado, decisiones, siguientes pasos).

**Última actualización:** 2026-12-03 · **Semana:** 1 (Investigar y dar identidad)

## Qué es
Mira+ es nuestra implementación de **MOVIES APP** (Parcial III, UTD): app Flutter + API AdonisJS 6 + MySQL, comunicándose de verdad. No se permiten UI estáticas, JSON fijos ni consumir APIs externas desde Flutter.

## Estado actual
| Área | Estado |
|---|---|
| Repo / GitFlow | `main` + `develop` en GitHub (privado). PR template y CONTRIBUTING |
| DB | MySQL 8.4 vía `docker-compose.yml` (raíz) |
| Backend | `/api/v1/health`, `/movies` (q, genre, year, upcoming, paginado), `/movies/:id`, `/genres`. Error handler unificado, `role` middleware listo. 8 tests Japa |
| Migraciones | users (con role), auth_access_tokens, genres, movies, movie_genres |
| Seeders | admin/user de prueba, 6 géneros, 8 películas |
| Frontend | Tema Mira+, ApiClient (Dio), shell tipo "Movies Lab" (sidebar ≥ 900 px · chips en celular), Cartelera y Detalle consumiendo la API, indicador `/health`. 9 tests |
| Otros módulos | Rutas con `ComingSoonScreen` (Estrenos, Eventos, Favoritos, Reseñas, Reservas, Avisos, Perfil, Admin, PLUS) |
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

## Siguientes pasos sugeridos (semana 2)
1. `feature/auth`: register, login, logout, `users/me` y la pantalla de Perfil/Login.
2. `feature/movies-upcoming`: pantalla de Estrenos (`?upcoming=true`).
3. Migraciones de cinemas, rooms, seats y showtimes.
4. Prototipos en Figma y casos de uso → `documentation/diagrams/`.

## Avisos del entorno
- Windows: `flutter run -d windows` requiere activar el **Modo desarrollador** (symlinks de plugins).
- `flutter build web --release` tardó ~33 min la primera vez en esta máquina.

Ver también: [architecture.md](architecture.md) · [design-tokens.md](design-tokens.md) · [conventions.md](conventions.md)
