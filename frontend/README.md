# Mira+ App (Flutter)

App móvil de Mira+. Consume **solo** la API propia (`/api/v1`).

## Correr en local

```bash
flutter pub get
flutter run -d chrome                      # web
flutter run -d windows                     # escritorio (requiere Modo desarrollador en Windows)
flutter run                                # emulador Android → usa http://10.0.2.2:3333
flutter run --dart-define=API_URL=http://192.168.1.50:3333/api/v1   # dispositivo físico
```

Verificación: `flutter analyze && flutter test`.

## Estructura (MVVM por feature)

```
lib/
├─ main.dart · app.dart            app.dart = composition root (providers + router)
├─ core/
│  ├─ api/          api_client.dart (único Dio), api_exception.dart, paged_result.dart, token_storage.dart
│  ├─ config/       env.dart (base URL por ambiente)
│  ├─ health/       GET /health → indicador "Entorno de demostración"
│  ├─ layouts/      app_shell.dart (sidebar ≥ 900 px · chips en celular)
│  ├─ router/       app_router.dart (go_router), app_modules.dart
│  ├─ theme/        app_colors · app_typography · app_theme
│  ├─ utils/        view_status.dart
│  └─ widgets/      AsyncView, BrandLogo, MonoLabel, ComingSoonScreen
└─ features/<feature>/
   ├─ models/        clases tipadas con fromJson / toJson
   ├─ services/      llaman a ApiClient; conocen los endpoints
   ├─ view_models/   ChangeNotifier: estado + lógica de la pantalla
   ├─ screens/       widgets de página (leen el ViewModel con Provider)
   └─ widgets/       piezas visuales del feature
```

Features: `auth`, `movies`, `events`, `cinemas`, `showtimes`, `reservations`, `favorites`, `reviews`, `profile`, `admin` y `plus`. Implementados: **auth**, **movies** (cartelera, búsqueda, estrenos y detalle), **events**, **cinemas**, **showtimes**, **reservations**, **favorites**, **reviews**, **profile** y **admin**; avisos y PLUS muestran `ComingSoonScreen`.

**Admin** (`/admin/*`, solo rol admin): `admin_routes.dart` arma un `ShellRoute` propio con `AdminShell` (sidebar de 240 px agrupado y contenido de 960 px, como una página de configuración de cuenta). Secciones: Resumen, Películas, Géneros, Eventos, Cines (con salas y editor del mapa), Funciones, Reservas, Usuarios y Reseñas. Las listas usan `AdminListViewModel<T>` y los formularios `AdminEditorViewModel<T>` + `AdminEditorState` (una subpágina por registro, 422 por campo, 409 en un `SnackBar`).

Flujo: **Screen → ViewModel → Service → ApiClient → HTTP → API**

## Reglas del equipo

1. **Los widgets no hacen HTTP ni guardan lógica.** Leen el estado del ViewModel y le delegan las acciones.
2. **Un solo `ApiClient`**, con la base URL (`Env.apiUrl`) y el token (`Authorization: Bearer`). Todo error llega como `ApiException(message, statusCode, errors)`.
3. **Modelos tipados** con `fromJson` / `toJson`. No se pasan `Map` sueltos entre capas.
4. **Cada pantalla maneja carga, vacío y error** con `ViewStatus` + `AsyncView` (el error tiene botón *Reintentar*).
5. **Colores y tipografía solo en el tema** (`core/theme/`). Los widgets usan `Theme.of(context)`, nunca hex.
6. **Nombres:** archivos `snake_case.dart`, clases `PascalCase`, variables `camelCase`.
7. Los ViewModels se crean en el router con `ChangeNotifierProvider`; los services, en `app.dart`.

## Identidad

| Token | Hex | Uso |
|---|---|---|
| background | `#0b0b10` | Fondo |
| surface | `#161622` | Cards, inputs |
| primary | `#7c3aed` | Item activo, CTA |
| accent | `#67c7ff` | "+", favoritos, foco |
| text1 | `#f8fafc` | Texto principal |
| text2 | `#94a3b8` | Texto secundario |
| success | `#4ade80` | Campo válido, botón al entrar |
| warning | `#fbbf24` | Estados intermedios: Bloq Mayús, contraseña «regular» |
| error | `#f87171` | Campo inválido, errores |

**Gradiente de marca:** primary → accent en diagonal (`BrandTheme.of(context).gradient`). Se usa en el botón principal cuando el formulario está listo y en la línea superior de las tarjetas de acceso.

**Movimiento** (`AppMotion`): 150 ms (íconos), 250 ms (bordes y brillos), 400 ms (banners, sacudida y confirmación), curva `easeOutCubic`. Con «reducir movimiento» del sistema, `AppMotion.of(context)` devuelve cero.

Fuentes (OFL, incluidas en `assets/fonts/`): **Sora** para títulos, **Inter** para el cuerpo y **JetBrains Mono** para las etiquetas. Son fuentes variables, así que `AppTypography` fija el eje `wght` de cada estilo.

Íconos de la app: `dart run flutter_launcher_icons` (se generan desde `assets/brand/app-icon.png`).
