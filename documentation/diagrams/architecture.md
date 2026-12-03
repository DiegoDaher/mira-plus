# Arquitectura

Cliente-servidor con REST, organizado en capas en ambos lados.

```mermaid
flowchart LR
  subgraph Flutter["App Flutter (MVVM)"]
    S[Screen] --> VM[ViewModel]
    VM --> SV[Service]
    SV --> AC[ApiClient · Dio]
  end

  subgraph Adonis["API AdonisJS 6"]
    R[Route /api/v1] --> MW[Middleware auth / role]
    MW --> V[Validator VineJS]
    V --> C[Controller]
    C --> BS[Service]
    BS --> Q[Query / Model Lucid]
  end

  AC -- "HTTP JSON + Bearer token" --> R
  Q --> DB[(MySQL 8.4)]
```

| Capa | Responsabilidad |
|---|---|
| Screen | Dibuja el estado; no hace HTTP |
| ViewModel | Estado de la pantalla (carga, vacío, error, datos) y acciones |
| Service (app) | Conoce los endpoints y mapea JSON a modelos |
| ApiClient | Base URL, token y conversión de errores |
| Middleware | Autenticación (401) y rol (403) |
| Validator | Reglas de entrada (422) |
| Controller | Coordina; no tiene reglas de negocio |
| Service (API) | Reglas de negocio y transacciones |
| Query / Model | Acceso a datos |
