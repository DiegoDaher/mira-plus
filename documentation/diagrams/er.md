# Diagrama ER

✅ = tabla ya migrada · las demás están planeadas.

```mermaid
erDiagram
  users ||--|| user_preferences : configura
  users ||--o{ user_favorite_genres : prefiere
  genres ||--o{ user_favorite_genres : ""
  users ||--o{ favorites : guarda
  users ||--o{ reviews : escribe
  users ||--o{ reservations : hace
  users ||--o{ notifications : recibe
  movies ||--o{ movie_genres : tiene
  genres ||--o{ movie_genres : clasifica
  movies ||--o{ favorites : ""
  movies ||--o{ reviews : ""
  movies ||--o{ showtimes : ""
  cinemas ||--o{ rooms : tiene
  cinemas ||--o{ events : aloja
  events ||--o{ event_movies : programa
  movies ||--o{ event_movies : ""
  rooms ||--o{ seats : tiene
  rooms ||--o{ showtimes : programa
  showtimes ||--o{ reservations : ""
  reservations ||--o{ reservation_seats : incluye
  seats ||--o{ reservation_seats : ""
  showtimes ||--o{ reservation_seats : "unique(showtime_id, seat_id)"
  reservations ||--o{ ticket_scans : "PLUS: intentos de entrada"
  users ||--o{ ticket_scans : "valida (admin)"

  users {
    int id PK
    string full_name
    string avatar_url
    string email UK
    string password
    enum role "user | admin"
    datetime last_login_at "nullable"
  }
  movies {
    int id PK
    string title
    string slug UK
    text synopsis
    smallint year
    smallint duration_min
    string classification
    decimal rating
    string poster_url
    string backdrop_url
    string trailer_url
    date release_date
    bool is_upcoming
  }
  genres {
    int id PK
    string name UK
    string slug UK
  }
  user_preferences {
    int user_id PK,FK
    enum preferred_language "es | en"
    string preferred_classification "AA | A | B | B15 | C | D"
    bool notify_releases
    bool notify_events
  }
  user_favorite_genres {
    int user_id PK,FK
    int genre_id PK,FK
  }
  movie_genres {
    int movie_id PK,FK
    int genre_id PK,FK
  }
  favorites {
    int user_id PK,FK
    int movie_id PK,FK
    timestamp created_at
  }
  reviews {
    int id PK
    int user_id FK "unique con movie_id"
    int movie_id FK
    tinyint rating "1-5"
    text comment
    timestamp created_at
    timestamp updated_at
  }
  events {
    int id PK
    int cinema_id FK
    string title
    string slug UK
    enum type "festival | premiere | marathon | special_screening"
    text description
    string poster_url
    datetime starts_at
    datetime ends_at
    decimal price
    int capacity
  }
  event_movies {
    int event_id PK,FK
    int movie_id PK,FK
    smallint position
  }
  cinemas {
    int id PK
    string name
    string slug UK
    string address
    string city
  }
  rooms {
    int id PK
    int cinema_id FK "unique con name"
    string name
    enum format "2D | 3D | IMAX"
  }
  seats {
    int id PK
    int room_id FK "unique con row y number"
    string row "A-H"
    tinyint number
    enum type "standard | vip | accessible"
  }
  showtimes {
    int id PK
    int movie_id FK
    int room_id FK "unique con starts_at"
    datetime starts_at "UTC"
    decimal price
    enum language "dub | sub"
  }
  reservations {
    int id PK
    int user_id FK
    int showtime_id FK
    string code UK "MP-XXXXX"
    enum status "confirmed | cancelled"
    decimal total
    string seat_labels "snapshot: F7, F8"
    timestamp cancelled_at
    timestamp checked_in_at "PLUS: entró a la sala"
    int checked_in_by FK "PLUS: admin que lo validó"
  }
  ticket_scans {
    int id PK
    int reservation_id FK "nullable: QR o código desconocido"
    int scanned_by FK "admin"
    enum result "valid | already_used | cancelled | too_early | expired | invalid"
    enum method "qr | code"
    timestamp created_at
  }
  reservation_seats {
    int reservation_id PK,FK
    int seat_id PK,FK
    int showtime_id FK "unique con seat_id"
    decimal price
  }
  notifications {
    int id PK
    int user_id FK
    enum type "release | event | reservation"
    string title
    string body
    string link "ruta de la app"
    int ref_id "película, evento o reserva"
    datetime read_at "null = sin leer"
    datetime created_at
  }
```

Implementadas en la semana 1: ✅ `users`, ✅ `auth_access_tokens`, ✅ `genres`, ✅ `movies` y ✅ `movie_genres`.

Implementadas en la semana 2: ✅ `user_preferences`, ✅ `user_favorite_genres` ✅ `cinemas`, ✅ `events`, ✅ `event_movies` y las columnas `users.avatar_url` y `movies.trailer_url`.

Agregada en la semana 2 (login, req. 7): la columna `users.last_login_at` (nullable; se actualiza en cada login y al registrarse). «Recordarme» no necesitó columna: `auth_access_tokens` ya guarda `name` (`remember` | `session`) y `expires_at` (30 días o 1 día).

Implementadas en la semana 2 (adelanto de la semana 4): ✅ `favorites` (PK compuesta: no hay favoritos repetidos) y ✅ `reviews` (`unique(user_id, movie_id)`: una reseña por usuario y película).

Implementadas en la semana 2 (adelanto de la semana 5, req. 13): ✅ `rooms` (formato de la sala, `unique(cinema_id, name)`) y ✅ `seats` (fila, número y tipo; `unique(room_id, row, number)`). El seed da 2 o 3 salas por cine, con filas A–H: G y H son VIP y las orillas de la fila A son lugares accesibles.

Implementada en la semana 2 (adelanto de la semana 5, req. 14): ✅ `showtimes` (`starts_at` en UTC, `unique(room_id, starts_at)` para no empalmar funciones en una sala, índice `(movie_id, starts_at)`). El precio base sale del formato de la sala (2D $75, 3D $95, IMAX $120). El seed crea 4 funciones diarias por sala, de hoy a 6 días.

Implementadas en la semana 2 (adelanto de la semana 5, req. 15): ✅ `reservations` (código único, total calculado en el servidor, `seat_labels` como copia para el historial) y ✅ `reservation_seats` (`unique(showtime_id, seat_id)`: un asiento no puede quedar en dos reservas de la misma función). Cancelar borra las filas de `reservation_seats` (libera los lugares) y deja la reserva como `cancelled`.

Semana 5 (panel de administración, req. 17): **sin cambios de esquema**. Las reglas de borrado viven en los services: si hay reservas confirmadas en funciones que aún no empiezan, borrar una película, cine, sala o función responde 409; si no las hay, las llaves foráneas en cascada se llevan salas, asientos, funciones y reservas pasadas. Un género en uso no se borra (409). El mapa de asientos de una sala solo se regenera si no tiene funciones próximas.

Semana 6 (PLUS · boleto digital con QR): ✅ columnas `reservations.checked_in_at` y `reservations.checked_in_by` (FK a `users`, `SET NULL`) y ✅ tabla `ticket_scans` (bitácora de cada intento de entrada; `reservation_id` en cascada y nulo cuando el QR o el código no corresponden a ninguna reserva). El QR no se guarda: se recalcula con HMAC-SHA256 y la `APP_KEY`. Detalle en [plus/](../plus/README.md).

Semana 6 (req. 16 · avisos): ✅ tabla `notifications` (`user_id` en cascada, `unique(user_id, type, ref_id)` para no avisar dos veces lo mismo, índice `(user_id, read_at)` para el contador). `ref_id` apunta a una película, un evento o una reserva según `type`; no es FK porque cambia de tabla. Los avisos de estrenos y eventos se insertan con `INSERT IGNORE … SELECT` para todos los usuarios con la preferencia activa (`COALESCE` trata como activa la cuenta sin fila de preferencias). Con esto están las 14 tablas sugeridas.
