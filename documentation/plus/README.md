# PLUS · Boleto digital con QR

**Responsable:** Michelle · **Rama:** `feature/plus-qr` · **Semana:** 6

## Propuesta

Una reserva de Mira+ (req. 15) termina en un código `MP-XXXXX` que se lee en voz alta en taquilla. El PLUS cambia eso por un **boleto digital con QR firmado** y cubre el ciclo completo de la entrada a la sala:

1. **El usuario** abre su boleto, muestra el QR (la pantalla sube el brillo sola) y entra. El boleto también abre **sin conexión**, que es justo lo que pasa en la puerta del cine.
2. **El personal (rol admin)** escanea el QR con la cámara, o escribe el código si el lector falla. La API dice de quién es el boleto, de qué función y si puede pasar, y registra la entrada **una sola vez**.
3. **La administración** ve la asistencia de cada función (cuántos entraron de los que compraron) y una **bitácora** con cada intento de entrada, incluidos los rechazados.

No es un requisito con otro nombre. El req. 15 solo crea la reserva; el PLUS agrega criptografía (HMAC), una regla de negocio nueva (la ventana de acceso y el uso único), concurrencia (dos puertas leen el mismo QR), persistencia propia (`ticket_scans` y las columnas de check-in), soporte sin conexión y uso de hardware (cámara y brillo).

## Cómo funciona

```mermaid
sequenceDiagram
  actor U as Usuario
  participant App as App Flutter
  participant API as API AdonisJS
  participant DB as MySQL
  actor A as Admin en la entrada

  U->>App: Abre «Boleto QR»
  App->>API: GET /reservations/me/tickets 🔒
  API->>API: firma MP1.id.código.HMAC(APP_KEY)
  API-->>App: boletos + qrToken + ventana de acceso
  App->>App: guarda la cartera en el dispositivo (sin conexión)
  U->>A: Muestra el QR (brillo al máximo)
  A->>App: La cámara lee el QR
  App->>API: POST /admin/tickets/verify 🛡️
  API-->>App: válido · a nombre de · función · asientos
  A->>App: «Registrar entrada»
  App->>API: POST /admin/tickets/check-in 🛡️
  API->>DB: transacción + FOR UPDATE sobre la reserva
  API->>DB: checked_in_at, checked_in_by + fila en ticket_scans
  API-->>App: 200 entrada registrada (409 si ya entró)
```

### El QR

El QR trae `MP1.<idReserva>.<código>.<firma>`:

- `firma` = HMAC-SHA256 con la `APP_KEY` del servidor sobre `MP1|id|código|idUsuario|idFunción`, en base64url (43 caracteres).
- Si se cambia cualquier carácter, la firma deja de coincidir y la API responde **422 `invalid`**. La comparación es de tiempo constante (`timingSafeEqual`).
- El QR **no lleva datos personales**. La puerta siempre le pregunta a la API, que es la única fuente de verdad: una captura de pantalla de un boleto que ya entró aparece como **ya usado**.

### Reglas de la entrada

| Caso | Resultado | HTTP |
|---|---|---|
| Firma válida, dentro de la ventana, primera vez | `valid`: se registra la entrada | 200 |
| El boleto ya entró | `already_used` (con la hora y quién lo validó) | 409 |
| QR alterado o inventado | `invalid` | 422 |
| La reserva está cancelada | `cancelled` | 422 |
| Faltan más de 2 h para la función | `too_early` | 422 |
| La película ya terminó | `expired` | 422 |
| Código escrito a mano que no existe | `invalid` | 404 |
| Sin token / rol `user` | — | 401 / 403 |

- **Ventana de acceso:** de 2 h antes del inicio (`CHECKIN_OPENS_MIN`) al final de la película (inicio + duración).
- **Uso único y concurrencia:** el check-in bloquea la fila de la reserva con `FOR UPDATE` dentro de una transacción. Si dos puertas leen el mismo QR al mismo tiempo, una recibe 200 y la otra 409 (hay un test para eso).
- **Bitácora:** cada intento, válido o no, queda en `ticket_scans` (resultado, método `qr`/`code`, admin y hora).
- **Una reserva que ya entró no se puede cancelar** (409).

## Dónde está el código

| Capa | Archivos |
|---|---|
| Migraciones | `1796322831480_add_check_in_to_reservations_table.ts`, `1796322831490_create_ticket_scans_table.ts` |
| Modelo | `app/models/ticket_scan.ts` · `Reservation.checkedInAt` |
| Servicio | `app/services/ticket_qr_service.ts` (firma, ventana, check-in, asistencia y bitácora) |
| Validación | `app/validators/ticket.ts` (`token` o `code`, uno de los dos obligatorio) |
| Controlador y rutas | `app/controllers/tickets_controller.ts` · `start/routes.ts` |
| Seeder | `database/seeders/11_ticket_seeder.ts` (boleto abierto para la demo y bitácora de ejemplo) |
| Tests API | `tests/functional/plus_tickets.spec.ts` (11 tests) |
| Flutter | `lib/features/plus/` (modelos, servicios, view models, pantallas y widgets) |
| Tests Flutter | `test/features/plus/digital_ticket_test.dart`, `door_check_test.dart` |

En Flutter:

- **`TicketWalletViewModel`** es global, como favoritos: sigue a la sesión, muestra primero la copia guardada y luego sincroniza. Sin red, enseña la copia con un aviso. Al cerrar sesión borra la copia del dispositivo.
- **`TicketQrScreen`** sube el brillo con `screen_brightness` y lo restaura al salir. En web no hace nada.
- **`DoorCheckViewModel`** pide primero una vista previa y luego el registro. Ignora el mismo QR repetido durante 4 s, porque la cámara lo reporta varias veces por segundo. Tiene el modo «Registrar al escanear» para filas largas.
- **`CameraDoorScanner`** usa `mobile_scanner` en Android, iOS, macOS y web; en Windows indica que se escriba el código a mano. Es inyectable, así que los tests usan un escáner falso.

## Pantallas

| Ruta | Quién | Qué muestra |
|---|---|---|
| `/plus` | usuario | «Mis boletos digitales»: boletos que todavía sirven, con su estado (abre a las…, abierto hasta…, usado) |
| `/plus` | admin | Pestañas «Validar entrada» (cámara + código a mano) y «Mis boletos» |
| `/plus/boleto/:id` | dueño | QR grande con el logo, código para dictar, estado y datos de la función |
| `/reservas/:id` | dueño | Botón «Mostrar QR» y estado «Entrada registrada» |
| `/admin/accesos` | admin | Asistencia por función (hoy / ayer) y bitácora filtrable por resultado |

Capturas: [boletos](../evidence/week6-plus-wallet.jpg) · [QR](../evidence/week6-plus-qr.jpg) · [validar entrada](../evidence/week6-plus-door.jpg) · [accesos](../evidence/week6-plus-access.jpg) · Evidencia HTTP: [week6-plus-http-checks.txt](../evidence/week6-plus-http-checks.txt)

## Guion de la demostración (5 min)

Antes: `node ace db:seed` el mismo día. El seeder 11 le deja a `user@miraplus.test` un boleto con el acceso abierto. Ten dos sesiones abiertas: el celular o el navegador del usuario, y otra ventana con el admin.

1. **(1 min) El boleto.** Como `user@`, entra a «Boleto QR»: se ven los boletos con su estado. Abre uno: QR con el logo, código y «Acceso abierto hasta las…». Menciona el brillo y la firma.
2. **(1 min) Sin conexión.** Apaga la API (o el wifi) y vuelve a «Boleto QR»: aparece el aviso ámbar «Sin conexión» y el QR sigue abriendo.
3. **(2 min) La puerta.** Como `admin@`, entra a `/plus` → «Validar entrada». Escanea el QR con la cámara o escribe el código: tarjeta verde con el nombre, la función y los asientos → «Registrar entrada». Escanea otra vez: **«No puede entrar · Ya usado»**, con la hora. Escribe un código de mañana: **«Aún no abre»**.
4. **(1 min) Administración.** Entra a «Ver accesos del día»: la función muestra 1 de N reservas dentro, y en la bitácora aparecen el intento válido, el repetido y el rechazado.
5. **Preguntas típicas:**
   - *¿Y si alguien edita el QR?* → 422 por la firma HMAC; se muestra en la evidencia HTTP.
   - *¿Y si dos acomodadores escanean a la vez?* → `FOR UPDATE` + test de concurrencia.
   - *¿Por qué no se guarda el QR en la BD?* → se puede recalcular y depende de la `APP_KEY`; si cambia la llave, todos los QR viejos quedan inválidos.

## Pruebas

```bash
cd backend && node ace test --files tests/functional/plus_tickets.spec.ts
cd frontend && flutter test test/features/plus
```
