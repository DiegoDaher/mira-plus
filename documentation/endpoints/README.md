# Endpoints — `/api/v1`

✅ implementado · ⬜ planeado. Auth: — público · 🔒 token · 🛡️ token + rol admin.

| Estado | Método | Ruta | Auth | Validación / notas |
|---|---|---|---|---|
| ✅ | GET | `/health` | — | 200 `{status, db}` · 503 si la DB no responde |
| ✅ | GET | `/movies` | — | `q` (1–100), `genre` (slug), `year` (1900–2100), `upcoming`, `sort` (`relevance`/`release`/`rating`/`popular`; 422 si es otro; `popular` agrega `favoritesCount`), `page`, `perPage` (≤ 50). Sin `sort`: más recientes primero. `upcoming=true`: solo fechas ≥ hoy, de la más próxima a la más lejana. Cada película trae `trailerUrl` |
| ✅ | GET | `/movies/:id` | — | `id` entero positivo · 404 si no existe · incluye `reviewsCount` y `reviewsAvg` (1–5, un decimal; `null` sin reseñas) |
| ✅ | GET | `/genres` | — | |
| ✅ | POST | `/auth/register` | — | `fullName` 2–120, `email` único (422), `password` 8–72 + `passwordConfirmation` · 201 `{data:{user, token, previousLoginAt: null}}` · token de 30 días · fija `user.lastLoginAt` |
| ✅ | POST | `/auth/login` | — | `email`, `password`, `remember` (booleano opcional; 422 si es otra cosa): `true` u omitido = token de 30 días (`name: remember`), `false` = 1 día (`name: session`) · 200 `{data:{user, token:{type, value, expiresAt}, previousLoginAt}}` (`previousLoginAt` = acceso anterior, `null` en el primero) · actualiza `users.last_login_at` · 401 credenciales inválidas |
| ✅ | POST | `/auth/logout` | 🔒 | revoca solo el token actual · 204 |
| ✅ | GET | `/auth/me` | 🔒 | usuario del token (incluye `lastLoginAt`) · 401 sin token, revocado o vencido |
| ✅ | GET | `/users/me` | 🔒 | cuenta + `preferences` (idioma, clasificación, avisos, `favoriteGenres`) |
| ✅ | PATCH | `/users/me` | 🔒 | `fullName` 2–120, `avatarUrl` URL http(s) o null |
| ✅ | PUT | `/users/me/preferences` | 🔒 | `preferredLanguage` es/en, `preferredClassification` AA/A/B/B15/C/D/null, `notifyReleases`, `notifyEvents`, `favoriteGenreIds` (existen en `genres`, ≤ 20, sin repetir). Campos omitidos no cambian |
| ✅ | PATCH | `/users/me/password` | 🔒 | `currentPassword` (422 si no coincide), `password` ≥ 8 + confirmación · 204 · cierra las demás sesiones |
| ✅ | GET | `/movies/upcoming` | — | atajo de `?upcoming=true` (acepta los mismos filtros) |
| ✅ | GET | `/movies/search?q=` | — | `q` obligatorio (1–100, coincidencia parcial; 422 si falta) + los filtros de `/movies`. Por defecto `sort=relevance`: primero los títulos que empiezan con `q` |
| ✅ | GET | `/events` | — | `type` (festival/premiere/marathon/special_screening), `cinema` (slug), `from`/`to` (ISO 8601), `includePast`, `page`, `perPage` (≤ 50). Por defecto solo eventos que no han terminado, en orden cronológico. Incluye `cinema` y `moviesCount` |
| ✅ | GET | `/events/:id` | — | incluye `cinema` y `movies` en orden de proyección · 404 si no existe |
| ✅ | POST | `/events` | 🛡️ | `cinemaId` y `movieIds` deben existir, `startsAt`/`endsAt` ISO 8601 (`endsAt` > `startsAt`), `price` ≥ 0 (2 decimales), `capacity`. Slug automático y único · 201 · 401 sin token · 403 si no es admin |
| ✅ | PATCH | `/events/:id` | 🛡️ | campos opcionales; `movieIds` reemplaza el programa |
| ✅ | DELETE | `/events/:id` | 🛡️ | 204 |
| ✅ | GET | `/cinemas` | — | `city` opcional (2–80; 422 si es más corta) · `{ data }` ordenado por ciudad y nombre, cada cine con `rooms` (`id`, `name`, `format` 2D/3D/IMAX) y `roomsCount` |
| ✅ | GET | `/cinemas/:id` | — | cine con sus salas; cada sala trae `seatsCount`, `vipSeats` y `accessibleSeats` · 404 si no existe |
| ✅ | GET | `/showtimes` | — | `movieId` o `cinemaId` (al menos uno; deben existir, 422) y `date` `YYYY-MM-DD`: día local de Durango, de hoy a 14 días (422 si es pasado, lejano o con otro formato). Solo funciones que no han empezado, en orden de hora · `{ data }` con `movie` (título, póster, clasificación, duración), `room` (nombre, formato) y `room.cinema`, `price`, `language` (`sub`/`dub`), `endsAt`, `seatsTotal` y `seatsAvailable` |
| ✅ | GET | `/showtimes/:id` | — | la función con película, sala y cine · 404 si no existe |
| ✅ | GET | `/favorites` | 🔒 | `{ data: Movie[] }` del usuario del token, el más reciente primero, con `genres` y `favoritedAt` |
| ✅ | POST | `/favorites` | 🔒 | `movieId` entero que exista (422) · 201 `{ data: Movie }` · 409 si ya es favorito |
| ✅ | DELETE | `/favorites/:movieId` | 🔒 | 204 · 404 si no era favorito (también si es favorito de otro usuario) |
| ✅ | GET | `/reviews` | — | `movieId`, `userId`, `page`, `perPage` (≤ 50) · `{ meta, data }`, la más reciente primero, con `user` (`id`, `fullName`, `avatarUrl`; nunca el email) y `movie` (`id`, `title`, `slug`, `posterUrl`) |
| ✅ | POST | `/reviews` | 🔒 | `movieId` que exista, `rating` entero 1–5, `comment` 3–1000 (422) · 201 `{ data }` · 409 si ya reseñaste esa película |
| ✅ | PATCH | `/reviews/:id` | 🔒 | `rating` y `comment` opcionales · solo el autor (403) · 404 si no existe |
| ✅ | DELETE | `/reviews/:id` | 🔒 | el autor o un admin (403 para los demás) · 204 |
| ✅ | GET | `/showtimes/:id/seats` | — | mapa de la función: `showtime`, `rows`, `columns`, `prices` por tipo (`standard`, `vip` +$40, `accessible`) y `seats[]` con `id`, `label`, `type`, `price` y `status` (`available`/`taken`) · 404 si no existe |
| ✅ | POST | `/reservations` | 🔒 | `showtimeId` que exista y `seatIds` de 1 a 8 ids distintos (422) · transacción con `FOR UPDATE` sobre la función · 422 si la función ya empezó o un asiento es de otra sala · 409 si un asiento ya está ocupado (`errors[]` trae cada asiento: `{ field: 'seatIds', rule: 'taken', message: 'E8', meta: { seatId } }`) · 201 `{ data }` con `code`, `status`, `total`, `seats` y la función completa |
| ✅ | GET | `/reservations/me` | 🔒 | `scope=upcoming` (por defecto: confirmadas que no han empezado, la más próxima primero) o `past` (ya pasaron o canceladas) · 422 con otro valor |
| ✅ | GET | `/reservations/:id` | 🔒 | el dueño o un admin (403 para los demás) · 404 si no existe |
| ✅ | POST | `/movies` | 🛡️ | `title`, `synopsis` (≥ 10), `year` 1900–2100, `durationMin` 30–400, `classification`, `rating` 0–10, `posterUrl`/`backdropUrl`/`trailerUrl` (http/https), `releaseDate`, `isUpcoming`, `genreIds` (existen, ≤ 8). Slug automático y único · 201 · 422 por campo |
| ✅ | PATCH | `/movies/:id` | 🛡️ | campos opcionales; `genreIds` reemplaza los géneros; el slug se conserva |
| ✅ | DELETE | `/movies/:id` | 🛡️ | 204 · 409 si tiene reservas confirmadas en funciones próximas; si no, borra en cascada |
| ✅ | POST | `/genres` | 🛡️ | `name` · 201 · 409 si el nombre ya existe |
| ✅ | PATCH | `/genres/:id` | 🛡️ | `name` · 409 si choca con otro |
| ✅ | DELETE | `/genres/:id` | 🛡️ | 204 · 409 si alguna película lo usa |
| ✅ | POST | `/cinemas` | 🛡️ | `name` (3–120), `address` (5–255), `city` (2–80) · slug automático · 201 |
| ✅ | PATCH | `/cinemas/:id` | 🛡️ | campos opcionales |
| ✅ | DELETE | `/cinemas/:id` | 🛡️ | 204 · 409 con reservas próximas en alguna sala; si no, borra salas, asientos y funciones |
| ✅ | POST | `/cinemas/:id/rooms` | 🛡️ | `name`, `format` (2D/3D/IMAX), `rows` 1–26, `seatsPerRow` 1–30, `vipRows` (`["E"]`), `accessibleSeats` (`["A1"]`): genera los asientos · 201 · 422 si una fila o asiento queda fuera del mapa · 409 si el nombre ya existe en el cine |
| ✅ | PATCH | `/rooms/:id` | 🛡️ | `name`, `format` |
| ✅ | PUT | `/rooms/:id/seats` | 🛡️ | mismo mapa que al crear; reemplaza los asientos · 409 si la sala tiene funciones próximas |
| ✅ | DELETE | `/rooms/:id` | 🛡️ | 204 · 409 con reservas próximas |
| ✅ | POST | `/showtimes` | 🛡️ | `movieId`, `roomId`, `startsAt` (ISO 8601, futuro), `price` 0–9999, `language` sub/dub · 201 · 422 `overlap` si choca con otra función de la sala (duración + 15 min de limpieza) |
| ✅ | PATCH | `/showtimes/:id` | 🛡️ | campos opcionales · 409 si tiene reservas y cambia película, sala u hora (el precio y el idioma sí se pueden cambiar) |
| ✅ | DELETE | `/showtimes/:id` | 🛡️ | 204 · 409 si tiene reservas confirmadas y aún no empieza |
| ✅ | GET | `/admin/stats` | 🛡️ | `totals`, `today` (funciones, reservas, ingresos), `occupancy` (7 días), `salesByDay` (7 días, día local) y `topMovies` (30 días) |
| ✅ | GET | `/admin/showtimes` | 🛡️ | `movieId`, `cinemaId`, `date`, `includePast`, `page`, `perPage` (≤ 100) · `{ meta, data }` con `reservationsCount` |
| ✅ | GET | `/admin/rooms/:id` | 🛡️ | la sala con su mapa (`rows`, `seatsPerRow`, `vipRows`, `accessibleSeats`) y `upcomingShowtimes` |
| ✅ | GET | `/admin/users` | 🛡️ | `q` (nombre o email), `role`, `page`, `perPage` · con `reservationsCount` y `reviewsCount` |
| ✅ | PATCH | `/admin/users/:id/role` | 🛡️ | `role` user/admin · 422 si es tu propia cuenta |
| ✅ | GET | `/admin/reservations` | 🛡️ | `q` (código o email), `status`, `cinemaId`, `date`, `page`, `perPage` · con usuario y función |
| ✅ | PATCH | `/admin/reservations/:id/cancel` | 🛡️ | cancela la reserva de cualquier usuario (libera los asientos) · 409 si ya estaba cancelada |
| ✅ | GET | `/admin/reviews` | 🛡️ | `q` (texto), `movieId`, `rating` 1–5, `page`, `perPage` · incluye el email del autor (se borra con `DELETE /reviews/:id`) |
| ✅ | PATCH | `/reservations/:id/cancel` | 🔒 | solo el dueño (403) y antes de la función (422) · libera los asientos y deja `status: cancelled` (los `seats` se conservan para el historial) · 409 si ya estaba cancelada · 409 si el boleto ya entró a la sala (PLUS) |

### PLUS · Boleto digital con QR

Detalle y guion de la demostración en [plus/](../plus/README.md). El QR es `MP1.<id>.<código>.<firma HMAC-SHA256>`; la entrada abre 2 h antes de la función y cierra al terminar la película.

| Estado | Método | Ruta | Auth | Validación / notas |
|---|---|---|---|---|
| ✅ | GET | `/reservations/:id/ticket` | 🔒 | solo el dueño (403) · 422 si está cancelada · 404 si no existe · `{ data }` = la reserva + `ticket: { qrToken, validFrom, validUntil }` |
| ✅ | GET | `/reservations/me/tickets` | 🔒 | boletos confirmados cuya película no ha terminado, el más próximo primero, cada uno con `ticket` (la app los guarda para mostrarlos sin conexión) |
| ✅ | POST | `/admin/tickets/verify` | 🛡️ | `token` (lo que leyó la cámara) o `code` `MP-XXXXX` (uno de los dos; 422 si faltan) · vista previa: **no registra nada** · `{ data: { result, message, checkedInAt, checkedInByName, validFrom, validUntil, reservation (con user.fullName) } }` · 422 `invalid` si la firma no coincide · 404 si el código no existe |
| ✅ | POST | `/admin/tickets/check-in` | 🛡️ | igual que `verify`, pero registra la entrada en una transacción con `FOR UPDATE` · 200 `valid` · **409 `already_used`** (`errors[0].meta`: `checkedInAt`, `checkedInBy`) · 422 con `errors[0].rule` = `invalid`, `cancelled`, `too_early` o `expired` · 404 código desconocido · cada intento queda en `ticket_scans` |
| ✅ | GET | `/admin/tickets/attendance` | 🛡️ | `date` `YYYY-MM-DD` (día local; hoy por defecto) · funciones de ese día con reservas, cada una con `reservationsCount`, `checkedInCount`, `seatsSold` y `seatsCheckedIn` |
| ✅ | GET | `/admin/ticket-scans` | 🛡️ | `showtimeId`, `result` (`valid`/`already_used`/`cancelled`/`too_early`/`expired`/`invalid`; 422 con otro), `date`, `page`, `perPage` (≤ 100) · `{ meta, data }`, lo más reciente primero, con `scanner` y la reserva (función, película, sala, comprador) |

### Req. 16 · Avisos

Se crean al publicar un evento (`POST /events`) o al marcar una película como próximo estreno (`POST/PATCH /movies`), solo para quien tiene activo `notifyEvents` / `notifyReleases`. Al leer la lista, la API agrega un recordatorio por cada reserva confirmada de las próximas 24 h. `unique(user_id, type, ref_id)`: nada se avisa dos veces.

| Estado | Método | Ruta | Auth | Validación / notas |
|---|---|---|---|---|
| ✅ | GET | `/notifications` | 🔒 | `unread` (booleano), `page`, `perPage` (≤ 50; 422 fuera de rango) · `{ meta, data }`, lo más reciente primero · cada aviso: `type` (`release`/`event`/`reservation`), `title`, `body`, `link` (ruta de la app), `refId`, `readAt` · oculta los estrenos o eventos si el usuario apagó esa preferencia |
| ✅ | GET | `/notifications/unread-count` | 🔒 | `{ data: { unread } }` (número de la campana) |
| ✅ | PATCH | `/notifications/:id/read` | 🔒 | solo el dueño (403) · 404 si no existe · `{ data }` con `readAt` |
| ✅ | PATCH | `/notifications/read-all` | 🔒 | `{ data: { updated } }` |
| ✅ | DELETE | `/notifications/:id` | 🔒 | 204 · solo el dueño (403) · 404 si no existe |

## Formato de error

```json
{ "message": "Los datos enviados no son válidos", "errors": [{ "field": "year", "rule": "number", "message": "The year field must be a number" }] }
```

Evidencias: [semana 1](../evidence/week1-http-checks.txt) · [semana 2, auth](../evidence/week2-auth-http-checks.txt) · [login: Recordarme y último acceso](../evidence/week2-login-http-checks.txt) · [semana 2, perfil](../evidence/week2-profile-http-checks.txt) · [semana 2, estrenos](../evidence/week2-upcoming-http-checks.txt) · [semana 2, eventos y roles](../evidence/week2-events-http-checks.txt) · [búsqueda](../evidence/week2-search-http-checks.txt) · [favoritos](../evidence/week2-favorites-http-checks.txt) · [reseñas](../evidence/week2-reviews-http-checks.txt) · [cines y salas](../evidence/week2-cinemas-http-checks.txt) · [horarios](../evidence/week2-showtimes-http-checks.txt) · [reservas](../evidence/week2-reservations-http-checks.txt) · [panel de administración](../evidence/week5-admin-http-checks.txt) · [PLUS: boleto digital con QR](../evidence/week6-plus-http-checks.txt) · [avisos](../evidence/week6-notifications-http-checks.txt)
