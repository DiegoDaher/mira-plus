<p align="center">
  <img src="assets/brand/mira-plus-logo.png" alt="Mira+ logo" width="180" />
</p>

<h1 align="center">Mira+</h1>

<p align="center">Plataforma móvil de cine: cartelera, estrenos, eventos, funciones y reservas simuladas, conectada a su propio backend.</p>

---

## Descripción

**Mira+** es nuestra implementación del proyecto integrador **MOVIES APP** (Parcial III). La app en Flutter consume una API REST propia en **AdonisJS 6**, que persiste en **MySQL**. No usa JSON estático ni consume APIs externas desde Flutter.

## Equipo

| Integrante | Rol | Módulos a cargo |
|---|---|---|
| Diego Daher Díaz Contreras | _Líder / Backend_ | _auth, movies_ |
| Manuel Alejandro Hernández Rubio | _Frontend_ | _cartelera, detalle_ |
| Adriana Alejandra Colin Muñoz | _Full-stack_ | _reservas, asientos, avisos (req. 16), casos de uso y manual_ |
| Michelle Cordova Torres | _QA / Docs_ | _PLUS: boleto digital con QR, pruebas_ |

> Cada integrante trabaja en sus propias ramas `feature/<modulo>` (ver [CONTRIBUTING.md](CONTRIBUTING.md)).

## PLUS asignado

**Boleto digital con QR** (responsable: Michelle). Cada reserva tiene un QR firmado con HMAC-SHA256 que se abre aunque no haya conexión. En la entrada, un admin lo escanea con la cámara (o escribe el código), la API valida la firma y la ventana de acceso y registra la entrada **una sola vez**, y el panel muestra la asistencia por función y la bitácora de accesos.

- Pantallas: `/plus` (boletos o «Validar entrada» para admins), `/plus/boleto/:id` y `/admin/accesos`.
- Código: `frontend/lib/features/plus/` · `backend/app/services/ticket_qr_service.ts`.
- Propuesta, reglas, seguridad y guion de la demo: [documentation/plus/](documentation/plus/README.md).

## Stack

| Capa | Tecnología | Versión |
|---|---|---|
| App móvil | Flutter / Dart | 3.50 / 3.14 |
| API | AdonisJS (Lucid, VineJS, Auth access tokens) | 6.x |
| Runtime | Node.js | 22.x (>= 20.6) |
| Base de datos | MySQL (Docker) | 8.4 |

## Estructura

```
mira-plus/
├─ backend/           API AdonisJS 6 (controllers · services · queries · validators)
├─ frontend/          App Flutter (MVVM por feature)
├─ documentation/     Expediente: diagramas, endpoints, evidencias, manual
├─ assets/brand/      Logo y paleta
├─ curren_repo_context/  Estado vivo del repo y decisiones
└─ docker-compose.yml MySQL de desarrollo
```

## Instalación paso a paso

Requisitos: Git, Docker Desktop, Node.js 22 y Flutter 3.50 o superior.

```bash
# 1. Clonar
git clone https://github.com/DiegoDaher/mira-plus.git
cd mira-plus

# 2. Base de datos
cp .env.example .env              # ajusta contraseñas si quieres
docker compose up -d              # espera a que el contenedor esté "healthy"

# 3. Backend
cd backend
cp .env.example .env              # usa los mismos DB_* que el .env de la raíz
npm install
node ace generate:key
node ace migration:run
node ace db:seed
node ace serve --hmr              # http://localhost:3333/api/v1/health

# 4. Frontend (en otra terminal)
cd frontend
flutter pub get
flutter run -d chrome             # o -d windows / un emulador Android
```

En un emulador Android la API se alcanza en `10.0.2.2`. Para usar otra URL: `flutter run --dart-define=API_URL=http://<ip>:3333/api/v1`.

## Usuarios de prueba (seeders)

| Rol | Email | Contraseña |
|---|---|---|
| Admin | `admin@miraplus.test` | `Admin123!` |
| Usuario | `user@miraplus.test` | `User123!` |

> Son credenciales solo de desarrollo y se crean con `node ace db:seed`.

## Documentación

- [documentation/](documentation/README.md): índice del expediente final
- [backend/README.md](backend/README.md): reglas de la API
- [frontend/README.md](frontend/README.md): reglas de la app
- [CONTRIBUTING.md](CONTRIBUTING.md): ramas, commits y PRs
