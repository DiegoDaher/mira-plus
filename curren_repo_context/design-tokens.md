# Tokens de diseño — Mira+

Fuente: `assets/brand/mira-plus-color-palette.png`. En código solo existen en `frontend/lib/core/theme/app_colors.dart`.

| Token | Hex | Mapeo en `ColorScheme` | Uso |
|---|---|---|---|
| background | `#0b0b10` | `scaffoldBackgroundColor` | Fondo |
| surface | `#161622` | `surface` | Cards, inputs, chips |
| surfaceHigh | `#1f1f2e` | `surfaceContainerHighest` | Menús desplegables |
| border | `#2a2a3c` | `outline` | Bordes, divisores |
| primary | `#7c3aed` | `primary` | Item activo del nav, CTA |
| accent | `#67c7ff` | `secondary` | "+" de la marca, favoritos, foco |
| text1 | `#f8fafc` | `onSurface` | Títulos |
| text2 | `#94a3b8` | `onSurfaceVariant` | Cuerpo y metadatos |
| success | `#4ade80` | `tertiary` | Punto "API conectada" |
| error | `#f87171` | `error` | Errores, API desconectada |
| warning | `#fbbf24` | `BrandTheme.warning` (ThemeExtension) | Bloq Mayús, contraseña «regular» |

**Gradiente de marca:** `BrandTheme.gradient` = primary `#7c3aed` → accent `#67c7ff` (topLeft → bottomRight). `BrandTheme.glow(color)` da el brillo (sombra difusa de 14 px) de foco o estado. `BrandTheme` vive en `core/theme/brand_theme.dart`, se registra en `AppTheme.dark.extensions` y `app_theme.dart` lo re-exporta.

## Movimiento (`app_motion.dart`)
| Token | Valor | Uso |
|---|---|---|
| `AppMotion.fast` | 150 ms | Íconos (✓, Bloq Mayús), texto del botón |
| `AppMotion.base` | 250 ms | Bordes, brillos, gradiente del botón, medidor de fuerza |
| `AppMotion.slow` | 400 ms | Banner de error, sacudida (`Shake`), pausa de éxito antes de navegar |
| `AppMotion.curve` | `easeOutCubic` | Todas |

`AppMotion.of(context, d)` devuelve `Duration.zero` con «reducir movimiento» (`MediaQuery.disableAnimations`); `Shake` y `BrandBar` tampoco se animan.

## Estados del formulario de acceso (`AuthField`)
El estado nunca depende solo del color. La validación en vivo empieza tras el primer blur o el primer envío.
| Estado | Borde | Brillo | Marca |
|---|---|---|---|
| Reposo | `outline` | — | ícono en `onSurfaceVariant` |
| Foco | `secondary` (acento) | acento 25 % | etiqueta e ícono en acento |
| Válido | `tertiary` (éxito) | — | ✓ `check_circle` |
| Advertencia | `warning` | ámbar 20 % | ícono de Bloq Mayús + «Bloq Mayús está activado» |
| Inválido | `error` | error 20 % | ícono de error + mensaje + sacudida de 6 px |

Botón principal (`BrandSubmitButton`, 52 px): incompleto = `surfaceContainerHighest` con borde (al tocarlo valida y marca los errores) · listo = gradiente de marca con brillo primario · enviando = spinner · éxito = `tertiary` con ✓ «¡Listo!» durante 400 ms. Tarjeta (`AuthCard`): logo, línea de 3 px con el gradiente que avanza mientras se envía y sacudida de 8 px ante un 401. Medidor de fuerza del registro: 4 segmentos; débil `error` · regular `warning` · buena `tertiary` · fuerte `secondary`, siempre con su texto.

## Loader de marca y bienvenida (`core/widgets/brand_loader.dart`, `splash_gate.dart`)
Sin colores nuevos. El logo es `assets/brand/mira-plus-logo-sm.png` (360 px, copia ligera del original; el logo no cambia).
| Pieza | Detalle |
|---|---|
| Halo (`BrandLoader`) | anillo base `border` 60 % · estela de 270° con `SweepGradient` transparente → primary 70 % → accent · pasada difusa (blur) para el brillo · «cabeza» `text1` con halo acento · 1 vuelta = **1.4 s** lineal |
| Logo | 52 % del diámetro, «respira» 0.95 ↔ 1.0 en **1.6 s** `easeInOut`; brillo radial primary 28 % detrás; entra con fundido al decodificarse |
| Tamaños | **56** en `AsyncView` (todas las cargas de pantalla) · **132** en la bienvenida |
| Bienvenida (`SplashScreen`) | fondo `background` + radial primary 16 % · halo 132 · wordmark «MIRA +» `headlineMedium` (el «+» en acento) · «PREPARANDO TU FUNCIÓN» en `labelSmall` mono `text2`; entra con fade + desliz de 12 px (800 ms) |
| Salida | fundido + zoom 1 → 1.08 en **450 ms** `easeOutCubic` cuando `restore()` terminó **y** pasaron 1.4 s; tope de 8 s |
| Reducir movimiento | halo completo y estático, sin respiración; salida sin animación |
| Nativo / web | Android/iOS: `flutter_native_splash` (fondo `#0b0b10` + isotipo). Web: splash HTML/CSS en `web/index.html` con la misma composición (`conic-gradient` + máscara), se retira en `flutter-first-frame` |
| No usar | en botones o acciones en línea (16–20 px): ahí sigue el `CircularProgressIndicator` pequeño |

## Tipografía (`app_typography.dart`)
| Estilo | Fuente | Uso |
|---|---|---|
| displayMedium 40/700 | Sora | Título del hero y del detalle |
| headlineMedium 26/700 | Sora | Títulos de sección ("Cartelera") |
| titleLarge 20/800 | Sora | Wordmark "MIRA +" |
| titleSmall 14/600 | Sora | Título del poster |
| body* | Inter | Textos |
| labelSmall 10.5 mono | JetBrains Mono | Etiquetas en mayúsculas ("EXPLORAR") |

## Radios (`AppRadius`)
sm 10 · md 12 · lg 16 (posters) · xl 20 (hero)

## Estados de asiento (mapa de reservas)
Sin colores nuevos: todo sale del `ColorScheme`. El estado nunca depende solo del color.
| Estado | Relleno | Borde | Marca |
|---|---|---|---|
| Disponible | `surfaceContainerHighest` | `outline` | número |
| VIP | `surfaceContainerHighest` | `secondary` (acento, 1.5 px) | número en acento · leyenda con precio |
| Accesible | `surfaceContainerHighest` | `outline` | ícono ♿ |
| Seleccionado | `primary` | `primary` | número en `onPrimary` |
| Ocupado | `surface` | `outline` | ✕ atenuada |

Botón de asiento de 32 px, separación 6 px y pasillo de 18 px. Boleto: código en JetBrains Mono 30 con color `secondary`. Funciones: `ShowtimeChip` de 180 px para que «Sala 3 · IMAX · ESP» no se corte.

## Layout de referencia
Sección "MOVIES LAB / EXPLORA EL PROYECTO" de la guía del curso:
- Escritorio: sidebar de 220 px y área principal.
- Celular (< 900 px): chips horizontales.
- Grilla de posters con `maxCrossAxisExtent` de 250 y relación 0.52.

## Panel admin (`features/admin/widgets/`)
Estructura de una página de configuración de cuenta, con los tokens de Mira+ (sin colores nuevos).
| Pieza | Medidas y tokens |
|---|---|
| Sidebar (≥ 900 px) | 240 px, `BrandLogo` + `MonoLabel('ADMINISTRACIÓN')`, «← Volver a Mira+» en acento; grupos CONTENIDO · OPERACIÓN · COMUNIDAD en mono; ítem activo con relleno `primary`, radio md y `BrandTheme.glow`; hover `surfaceHigh` |
| Celular (< 900 px) | barra superior con ← y la lista de secciones como pantalla raíz |
| Contenido | centrado, máx. 960 px; encabezado = etiqueta mono + título Sora + descripción + acción principal (`FilledButton` «Nueva …») |
| Tarjeta (`AdminSectionCard`, `AdminFormCard`) | `Material` `surface`, radio xl, borde `border`; filas separadas por divisores |
| Fila (`AdminRowTile`) | icono o póster · título · subtítulo `text2` · insignias (`AdminBadge`, mono) · `›`; hover `AppMotion.fast` |
| Resumen | `StatTile` con icono en contenedor tintado; barras de ventas de 7 días en `primary` (hoy con el gradiente de marca) |
| Editor de sala | celdas como `SeatButton`: tocar la letra de una fila alterna VIP, tocar un asiento alterna accesible; candado ámbar (`warning`) si hay funciones próximas |
| Transición | `AnimatedSwitcher` fade + desliz de 8 px, `AppMotion.base`, `easeOutCubic`; respeta reducir movimiento |
| Errores | 422 → borde `error` en el campo + sacudida de la tarjeta; 409 → `SnackBar` con el motivo del servidor |
