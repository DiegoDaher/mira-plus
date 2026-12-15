# Expediente — Mira+

Índice de lo que pide la entrega final. Cada sección se marca cuando su evidencia está lista.

> **Avance por requisito, semana y responsable:** [checklist/](checklist/README.md).

| # | Entregable | Ubicación | Estado |
|---|---|---|---|
| 1 | Identidad: nombre, logo, colores, tipografía | [../assets/brand/](../assets/brand/), [../frontend/README.md](../frontend/README.md#identidad) | ✅ |
| 2 | Diagrama de arquitectura | [diagrams/architecture.md](diagrams/architecture.md) | ✅ |
| 3 | Diagrama ER | [diagrams/er.md](diagrams/er.md) | ✅ 14 de 14 tablas sugeridas, más 5 propias |
| 4 | Casos de uso | [diagrams/use-cases.md](diagrams/use-cases.md) | ✅ |
| 5 | Prototipos (Figma) | _enlace pendiente_ | ⬜ |
| 6 | Migraciones | [../backend/database/migrations/](../backend/database/migrations/) | ✅ 19 tablas: las 14 sugeridas (incluida `notifications`) más tokens, user_preferences, user_favorite_genres, event_movies y ticket_scans (PLUS) |
| 7 | Endpoints documentados + evidencias HTTP | [endpoints/](endpoints/README.md), [evidence/](evidence/) | ✅ movies, estrenos, genres, auth, perfil, eventos, cines, horarios, reservas, panel de administración, PLUS y avisos |
| 8 | Capturas de validadores y middleware | [evidence/](evidence/) | 🟡 validación 422, middleware `auth` 401, middleware `role` 403 |
| 9 | Demo del PLUS (boleto digital con QR) | [plus/](plus/README.md) · [evidencia HTTP](evidence/week6-plus-http-checks.txt) | ✅ |
| 10 | Pruebas funcionales | [../backend/tests/functional/](../backend/tests/functional/), [../frontend/test/](../frontend/test/) | 🟡 |
| 11 | Manual de usuario | [manual/](manual/README.md) | ✅ |
| 12 | Checklist de avance (20 requisitos, actividades por semana, responsables y evidencias) | [checklist/](checklist/README.md) | 🟡 se actualiza en cada PR |

## Carpetas

- `diagrams/`: arquitectura, ER y casos de uso (Mermaid, se ve directo en GitHub).
- `endpoints/`: tabla de endpoints. Aquí también van las colecciones de Postman o Bruno.
- `evidence/`: capturas y respuestas HTTP. Nombre sugerido: `semanaN-<tema>.png|txt`.
- `manual/`: manual de usuario con capturas.
- `plus/`: propuesta, reglas y guion de la demostración del PLUS.
- `checklist/`: avance del proyecto contra el documento y la página del docente. Cada ítem tiene responsable, estado y evidencia.
