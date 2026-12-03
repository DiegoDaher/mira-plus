# Diagrama ER

✅ = tabla ya migrada · las demás están planeadas.

```mermaid
erDiagram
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
  rooms ||--o{ seats : tiene
  rooms ||--o{ showtimes : programa
  showtimes ||--o{ reservations : ""
  reservations ||--o{ reservation_seats : incluye
  seats ||--o{ reservation_seats : ""
  showtimes ||--o{ reservation_seats : "unique(showtime_id, seat_id)"

  users {
    int id PK
    string full_name
    string email UK
    string password
    enum role "user | admin"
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
    date release_date
    bool is_upcoming
  }
  genres {
    int id PK
    string name UK
    string slug UK
  }
  movie_genres {
    int movie_id PK,FK
    int genre_id PK,FK
  }
  favorites {
    int user_id FK
    int movie_id FK
  }
  reviews {
    int id PK
    int user_id FK
    int movie_id FK
    tinyint rating "1-5"
    text comment
  }
  events {
    int id PK
    int cinema_id FK
    string title
    datetime starts_at
  }
  cinemas {
    int id PK
    string name
    string address
  }
  rooms {
    int id PK
    int cinema_id FK
    string name
  }
  seats {
    int id PK
    int room_id FK
    string row
    int number
  }
  showtimes {
    int id PK
    int movie_id FK
    int room_id FK
    datetime starts_at
    decimal price
  }
  reservations {
    int id PK
    int user_id FK
    int showtime_id FK
    enum status
  }
  reservation_seats {
    int reservation_id FK
    int showtime_id FK
    int seat_id FK
  }
  notifications {
    int id PK
    int user_id FK
    string title
    bool read
  }
```

Implementadas en la semana 1: ✅ `users`, ✅ `auth_access_tokens`, ✅ `genres`, ✅ `movies` y ✅ `movie_genres`.
