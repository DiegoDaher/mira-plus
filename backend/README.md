# Mira+ API (AdonisJS 6)

API REST de Mira+. Versión de rutas: **`/api/v1`**.

## Correr en local

```bash
# desde la raíz: docker compose up -d   (MySQL 8.4)
cp .env.example .env
npm install
node ace generate:key
node ace migration:run
node ace db:seed
npm run dev                 # http://localhost:3333/api/v1/health
```

| Script | Qué hace |
|---|---|
| `npm run dev` | Servidor con HMR |
| `npm test` | Pruebas Japa (requiere DB migrada y con seed) |
| `npm run lint` / `npm run typecheck` | ESLint + Prettier / TypeScript |

## Estructura

```
app/
├─ controllers/   coordinan: validan → llaman al service → responden
├─ services/      reglas de negocio (transacciones, permisos, cálculos)
├─ queries/       consultas reutilizables o complejas (Lucid query builder)
├─ validators/    esquemas VineJS de cada endpoint
├─ middleware/    auth, role
├─ models/        modelos Lucid y relaciones
└─ exceptions/    handler.ts: formato único de error
database/
├─ migrations/    una migración por cambio de esquema
└─ seeders/       01_user · 02_genre · 03_movie
start/routes.ts   rutas agrupadas en /api/v1
start/kernel.ts   middleware global y nombrado (auth, role)
tests/functional  pruebas HTTP
```

Flujo de una petición: **Route → Middleware (auth/role) → Validator → Controller → Service → Query/Model → MySQL**

## Reglas del equipo

1. **Controllers delgados.** Leen la petición validada, llaman a un service y responden. Ninguna regla de negocio vive ahí.
2. **Toda regla de negocio va en `services/`**, y las consultas repetidas o complejas en `queries/`.
3. **Todo endpoint que recibe datos tiene un validator VineJS**: email, password, IDs, fechas, calificación 1–5 y disponibilidad de asientos. Los query strings también se validan.
4. **Códigos de estado consistentes:**

   | Código | Cuándo |
   |---|---|
   | 200 / 201 | OK / recurso creado |
   | 401 | Falta el token o es inválido |
   | 403 | Autenticado pero sin el rol requerido |
   | 404 | Recurso o ruta inexistente |
   | 409 | Conflicto (p. ej. el asiento ya está reservado) |
   | 422 | Falló la validación |

5. **Un solo formato de error**, que produce `app/exceptions/handler.ts`:
   ```json
   { "message": "Los datos enviados no son válidos", "errors": [{ "field": "year", "rule": "number", "message": "..." }] }
   ```
6. **Rutas privadas:** `.use(middleware.auth())`. **Admin:** `.use([middleware.auth(), middleware.role({ roles: ['admin'] })])`.
7. **Contraseñas con hash** en el hook del modelo `User` (`withAuthFinder` con scrypt). Nunca se guardan en texto plano ni se serializan.
8. **Reservas:** índice `unique(showtime_id, seat_id)` en `reservation_seats` y creación dentro de `db.transaction()` en el service. No se deben duplicar asientos; si choca, se responde 409.
9. **Migraciones:** cualquier cambio de esquema se hace con una migración **nueva**, nunca editando una que ya corrió en `develop`.
10. **`.env` nunca se sube a git**; solo `.env.example`, sin claves.

## Endpoints actuales

| Método | Ruta | Auth | Descripción |
|---|---|---|---|
| GET | `/api/v1/health` | — | Estado de la API y de la DB |
| GET | `/api/v1/movies?q=&genre=&year=&upcoming=&page=&perPage=` | — | Catálogo paginado con filtros |
| GET | `/api/v1/movies/:id` | — | Detalle con géneros |
| GET | `/api/v1/genres` | — | Lista de géneros |

La tabla completa (incluidos los endpoints planeados) está en [../documentation/endpoints/README.md](../documentation/endpoints/README.md).

## Notas

- `config/database.ts` habilita `allowPublicKeyRetrieval` **solo fuera de producción**, porque MySQL 8.4 en Docker usa `caching_sha2_password` sin SSL.
- Los posters del seed son URLs de imágenes guardadas en **nuestra** base de datos. La app nunca consume una API externa de películas.
