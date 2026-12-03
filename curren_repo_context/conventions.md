# Convenciones (resumen)

- **Ramas:** `main` (entregas, sin push directo) · `develop` · `feature/<modulo>` · `fix/<desc>` · `docs/<tema>`.
- **Commits:** `tipo(scope): descripción`, p. ej. `feat(movies): búsqueda por género`.
- **PRs** hacia `develop`, con la plantilla `.github/pull_request_template.md` (qué cambia, cómo probarlo, autor).
- **Backend:** controllers delgados; validator VineJS en todo input; códigos 200/201/401/403/404/409/422; migraciones nuevas en vez de editar las existentes; `.env` fuera de git.
- **Frontend:** los widgets no hacen HTTP; un solo ApiClient; modelos con fromJson/toJson; estados de carga, vacío y error; colores y fuentes solo en el tema; archivos `snake_case.dart`.
- **Verificar antes del PR:** `npm run lint && npm run typecheck && npm test` (backend) · `flutter analyze && flutter test` (frontend).
- **Credenciales de prueba** (solo dev): ver la tabla del README raíz.

Detalle completo: `CONTRIBUTING.md`, `backend/README.md` y `frontend/README.md`.
