# Endpoints — `/api/v1`

✅ implementado · ⬜ planeado. Auth: — público · 🔒 token · 🛡️ token + rol admin.

| Estado | Método | Ruta | Auth | Validación / notas |
|---|---|---|---|---|
| ✅ | GET | `/health` | — | 200 `{status, db}` · 503 si la DB no responde |
| ✅ | GET | `/movies` | — | `q` (1–100), `genre` (slug), `year` (1900–2100), `upcoming`, `page`, `perPage` (≤ 50) |
| ✅ | GET | `/movies/:id` | — | `id` entero positivo · 404 si no existe |
| ✅ | GET | `/genres` | — | |
| ⬜ | POST | `/auth/register` | — | email único, password ≥ 8 · 201 |
| ⬜ | POST | `/auth/login` | — | devuelve el token |
| ⬜ | POST | `/auth/logout` | 🔒 | |
| ⬜ | GET | `/users/me` | 🔒 | |
| ⬜ | PATCH | `/users/me` | 🔒 | |
| ⬜ | GET | `/movies/upcoming` | — | atajo de `?upcoming=true` |
| ⬜ | GET | `/movies/search?q=` | — | atajo de `?q=` |
| ⬜ | GET | `/events` | — | |
| ⬜ | POST | `/events` | 🛡️ | 403 si no es admin |
| ⬜ | GET | `/cinemas` | — | |
| ⬜ | GET | `/showtimes?movieId=&date=` | — | |
| ⬜ | GET | `/favorites` | 🔒 | |
| ⬜ | POST | `/favorites` | 🔒 | 409 si ya existe |
| ⬜ | DELETE | `/favorites/:movieId` | 🔒 | |
| ⬜ | POST | `/reviews` | 🔒 | rating 1–5 |
| ⬜ | POST | `/reservations` | 🔒 | transacción · 409 si el asiento está ocupado |
| ⬜ | GET | `/reservations/me` | 🔒 | |

## Formato de error

```json
{ "message": "Los datos enviados no son válidos", "errors": [{ "field": "year", "rule": "number", "message": "The year field must be a number" }] }
```

Evidencias de la semana 1: [../evidence/week1-http-checks.txt](../evidence/week1-http-checks.txt)
