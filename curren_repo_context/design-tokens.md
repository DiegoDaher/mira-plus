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
