# Casos de uso

Quién hace qué en Mira+. Los actores **se heredan**: un usuario puede hacer todo lo que hace un invitado, y un admin todo lo que hace un usuario.

- **Invitado:** cualquiera que abre la app sin sesión.
- **Usuario:** tiene cuenta (rol `user`).
- **Admin:** rol `admin`. Gestiona el contenido y valida la entrada en la sala (PLUS).

## Diagrama

Mermaid no tiene un tipo de diagrama de casos de uso. Este diagrama usa un `flowchart` en el que los actores van a la izquierda y los casos de uso son los nodos redondeados.

```mermaid
flowchart LR
  I([👤 Invitado])
  U([👤 Usuario])
  A([🛡️ Admin])
  U -. hereda .-> I
  A -. hereda .-> U

  subgraph Catalogo["Catálogo"]
    CU01(CU-01 Ver cartelera y detalle)
    CU02(CU-02 Buscar y filtrar películas)
    CU03(CU-03 Ver próximos estrenos)
    CU04(CU-04 Ver eventos)
    CU05(CU-05 Ver cines, salas y horarios)
    CU06(CU-06 Leer reseñas)
  end

  subgraph Cuenta["Cuenta"]
    CU07(CU-07 Registrarse e iniciar sesión)
    CU08(CU-08 Editar perfil y preferencias)
    CU09(CU-09 Guardar favoritos)
    CU10(CU-10 Publicar una reseña)
    CU11(CU-11 Consultar avisos)
  end

  subgraph Reservas["Reservas"]
    CU12(CU-12 Reservar asientos)
    CU13(CU-13 Consultar y cancelar reservas)
    CU14(CU-14 Mostrar boleto QR · PLUS)
  end

  subgraph Admin["Administración"]
    CU15(CU-15 Gestionar catálogo, cines, funciones y eventos)
    CU16(CU-16 Gestionar usuarios, reservas y reseñas)
    CU17(CU-17 Validar entrada con QR · PLUS)
    CU18(CU-18 Consultar bitácora de accesos · PLUS)
  end

  I --- CU01 & CU02 & CU03 & CU04 & CU05 & CU06 & CU07
  U --- CU08 & CU09 & CU10 & CU11 & CU12 & CU13 & CU14
  A --- CU15 & CU16 & CU17 & CU18

  CU12 -. «include» .-> CU05
  CU14 -. «extend» .-> CU13
  CU17 -. «include» .-> CU18
  CU15 -. «genera» .-> CU11
```

`CU-15 «genera» CU-11`: cuando el admin publica un evento o marca una película como próximo estreno, se crea un aviso para cada usuario que lo tiene activado en sus preferencias.

## Detalle

| CU | Caso de uso | Actor | Flujo principal | Alternos y errores | Pantalla | API | Req. |
|---|---|---|---|---|---|---|---|
| 01 | Ver cartelera y detalle | Invitado | Abre Cartelera → toca un póster → ve sinopsis, clasificación, géneros y tráiler | Sin conexión: mensaje con «Reintentar» | `/cartelera`, `/cartelera/:id` | `GET /movies`, `GET /movies/:id` | 4 |
| 02 | Buscar y filtrar | Invitado | Escribe en el buscador → filtra por género y año → ordena | Sin resultados: «Limpiar filtros» | `/cartelera` | `GET /movies/search`, `GET /genres` | 9, 12 |
| 03 | Ver próximos estrenos | Invitado | Abre Estrenos → ve la fecha, la cuenta regresiva y el tráiler | — | `/estrenos` | `GET /movies/upcoming` | 5 |
| 04 | Ver eventos | Invitado | Abre Eventos → filtra por tipo → abre uno y ve sus películas | — | `/eventos`, `/eventos/:id` | `GET /events` | 6 |
| 05 | Ver cines y horarios | Invitado | Elige un cine o «Ver funciones» de una película → elige un día de la semana | Día sin funciones: estado vacío | `/cines/:id`, `/cartelera/:id/funciones` | `GET /cinemas`, `GET /showtimes` | 13, 14 |
| 06 | Leer reseñas | Invitado | Abre Reseñas o la sección del detalle | — | `/resenas` | `GET /reviews` | 11 |
| 07 | Registrarse e iniciar sesión | Invitado | Llena el formulario → entra con «Recordarme» opcional | 422 por campo · 401 por credenciales | `/registro`, `/login` | `POST /auth/register`, `POST /auth/login` | 7 |
| 08 | Editar perfil y preferencias | Usuario | Abre Perfil → cambia nombre, géneros favoritos, idioma y avisos → guarda | 422 · contraseña actual incorrecta | `/perfil` | `GET/PUT /users/me…` | 8 |
| 09 | Guardar favoritos | Usuario | Toca el corazón en un póster o en el detalle | Invitado: pide iniciar sesión · 409 si ya estaba | `/favoritos` | `GET/POST/DELETE /favorites` | 10 |
| 10 | Publicar una reseña | Usuario | En el detalle elige de 1 a 5 estrellas → escribe → publica, edita o borra | 409 si ya reseñó · 403 en la de otro | `/cartelera/:id` | `POST/PATCH/DELETE /reviews` | 11 |
| 11 | Consultar avisos | Usuario | Ve el número en la campana → abre Avisos → toca uno para ir al estreno, evento o reserva | Desliza para borrar · «Marcar todo como leído» · no recibe lo que apagó en Perfil | `/avisos` | `GET/PATCH/DELETE /notifications…` | 16 |
| 12 | Reservar asientos | Usuario | Elige la función → marca hasta 8 asientos en el mapa → confirma | 409 si otro ganó el asiento (se marca en el mapa) · 422 | `/reservas/funcion/:id` | `GET /showtimes/:id/seats`, `POST /reservations` | 15 |
| 13 | Consultar y cancelar reservas | Usuario | Abre Reservas → ve próximas, pasadas y canceladas → cancela con confirmación | 409 si ya entró a la sala o ya estaba cancelada | `/reservas`, `/reservas/:id` | `GET /reservations/me`, `PATCH /reservations/:id/cancel` | 15 |
| 14 | Mostrar boleto QR (PLUS) | Usuario | «Mostrar QR» en la reserva o «Boleto QR» → sube el brillo → enseña el QR en la entrada | Funciona sin conexión con el último boleto guardado · sello USADO / VENCIDO | `/plus`, `/plus/boleto/:id` | `GET /reservations/me/tickets`, `GET /reservations/:id/ticket` | PLUS |
| 15 | Gestionar contenido | Admin | Panel → Películas, Géneros, Eventos, Cines y salas o Funciones → crear, editar o borrar | 409 si tiene reservas próximas · 422 si la función se empalma | `/admin/*` | escrituras 🛡️ | 17 |
| 16 | Gestionar usuarios, reservas y reseñas | Admin | Cambia roles, cancela reservas y modera reseñas | 422 si intenta cambiar su propio rol | `/admin/usuarios`, `/admin/reservas`, `/admin/resenas` | `/admin/users…` 🛡️ | 17 |
| 17 | Validar entrada con QR (PLUS) | Admin | «Boleto QR» → «Validar entrada» → escanea con la cámara o escribe el código → «Registrar entrada» | 409 ya usado · 422 alterado, cancelado, temprano o vencido · 404 código inexistente | `/plus` | `POST /admin/tickets/verify`, `POST /admin/tickets/check-in` | PLUS |
| 18 | Consultar bitácora de accesos (PLUS) | Admin | Panel → Accesos → filtra por función o resultado → ve entrados de vendidos | — | `/admin/accesos` | `GET /admin/ticket-scans`, `GET /admin/tickets/attendance` | PLUS |

Los pasos de cada pantalla, con capturas, están en el [manual de usuario](../manual/README.md).
