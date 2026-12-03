# Cómo contribuir a Mira+

## Ramas (GitFlow)

| Rama | Uso |
|---|---|
| `main` | Solo entregas estables. **Nunca push directo.** Se actualiza con un PR desde `develop`. |
| `develop` | Integración diaria. Todas las features llegan aquí por PR. |
| `feature/<modulo>` | Trabajo nuevo, p. ej. `feature/movies-search`, `feature/reservations`. |
| `fix/<descripcion>` | Correcciones, p. ej. `fix/auth-token-expiry`. |
| `docs/<tema>` | Solo documentación. |

```bash
git switch develop && git pull
git switch -c feature/movies-search
# ... commits ...
git push -u origin feature/movies-search
gh pr create --base develop
```

## Commits convencionales

Formato: `tipo(scope): descripción en presente`

- `feat(movies): búsqueda por género`
- `fix(auth): devolver 401 cuando el token expira`
- `docs: endpoints de reservas`
- `test(reservations): asiento duplicado devuelve 409`
- `chore`, `refactor`, `style`, `perf`

Los scopes coinciden con los features: `auth`, `movies`, `events`, `cinemas`, `showtimes`, `reservations`, `favorites`, `reviews`, `profile`, `admin`, `plus`, `core`, `db`.

## Pull Requests

- Van siempre hacia `develop` (excepto el PR de entrega `develop → main`).
- La descripción dice **qué** cambia, **cómo probarlo** y **quién lo hizo** (usa la plantilla).
- Al menos una revisión de otro integrante antes de hacer merge.
- Cada integrante tiene sus propias features para que sus commits se vean en el historial.

## Reglas rápidas

- `.env` nunca se sube; solo `.env.example` sin claves.
- Cualquier cambio de esquema se hace con **una migración nueva**, nunca editando una que ya corrió.
- Antes de abrir un PR: `npm run lint && node ace test` (backend) y `flutter analyze && flutter test` (frontend).

## Para el dueño del repo

En GitHub → Settings → Branches, agrega una regla de protección para `main` (y opcionalmente `develop`) que requiera un PR y una aprobación.
