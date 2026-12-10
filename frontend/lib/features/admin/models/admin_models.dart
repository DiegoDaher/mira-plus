import '../../auth/models/auth_user.dart';
import '../../cinemas/models/cinema.dart';
import '../../movies/models/genre.dart';
import '../../reservations/models/reservation.dart';
import '../../reviews/models/review.dart';
import '../../showtimes/models/showtime.dart';

/// Requirement 17: shapes only the admin endpoints return. Public models
/// (Movie, Cinema, Showtime, Reservation, Review, CinemaEvent) are reused as they are.

/// Classifications accepted by the API (`movies.classification`).
const movieClassifications = ['AA', 'A', 'B', 'B15', 'C', 'D'];

/// A genre with how many movies use it (GET /genres).
class AdminGenre {
  const AdminGenre({required this.genre, required this.moviesCount});

  final Genre genre;
  final int moviesCount;

  int get id => genre.id;
  String get name => genre.name;

  factory AdminGenre.fromJson(Map<String, dynamic> json) => AdminGenre(
    genre: Genre.fromJson(json),
    moviesCount: (json['moviesCount'] as num?)?.toInt() ?? 0,
  );
}

/// How a room's seats are generated: rows A… × seats per row, whole VIP rows,
/// single accessible seats (labels like "A1").
class RoomLayout {
  const RoomLayout({
    required this.rows,
    required this.seatsPerRow,
    this.vipRows = const [],
    this.accessibleSeats = const [],
  });

  static const maxRows = 26;
  static const maxSeatsPerRow = 30;

  /// The seeded rooms: 8 rows, the last two VIP and both ends of row A accessible.
  static const standard = RoomLayout(
    rows: 8,
    seatsPerRow: 12,
    vipRows: ['G', 'H'],
    accessibleSeats: ['A1', 'A12'],
  );

  final int rows;
  final int seatsPerRow;
  final List<String> vipRows;
  final List<String> accessibleSeats;

  List<String> get rowLetters => List.generate(rows, (i) => String.fromCharCode(65 + i));

  int get total => rows * seatsPerRow;

  SeatType typeOf(String row, int number) {
    if (accessibleSeats.contains('$row$number')) return SeatType.accessible;
    if (vipRows.contains(row)) return SeatType.vip;
    return SeatType.standard;
  }

  int count(SeatType type) {
    var n = 0;
    for (final row in rowLetters) {
      for (var i = 1; i <= seatsPerRow; i++) {
        if (typeOf(row, i) == type) n++;
      }
    }
    return n;
  }

  /// Keeps only VIP rows / accessible seats that still exist after resizing.
  RoomLayout copyWith({
    int? rows,
    int? seatsPerRow,
    List<String>? vipRows,
    List<String>? accessibleSeats,
  }) {
    final r = rows ?? this.rows;
    final s = seatsPerRow ?? this.seatsPerRow;
    final letters = List.generate(r, (i) => String.fromCharCode(65 + i));
    return RoomLayout(
      rows: r,
      seatsPerRow: s,
      vipRows: (vipRows ?? this.vipRows).where(letters.contains).toList(),
      accessibleSeats: (accessibleSeats ?? this.accessibleSeats).where((label) {
        final n = int.tryParse(label.substring(1)) ?? 0;
        return letters.contains(label[0]) && n >= 1 && n <= s;
      }).toList(),
    );
  }

  /// Tapping a seat in the editor: standard → accessible → standard.
  RoomLayout toggleAccessible(String label) => copyWith(
    accessibleSeats: accessibleSeats.contains(label)
        ? (accessibleSeats.where((l) => l != label).toList())
        : [...accessibleSeats, label],
  );

  RoomLayout toggleVipRow(String row) => copyWith(
    vipRows: vipRows.contains(row) ? vipRows.where((r) => r != row).toList() : [...vipRows, row],
  );

  factory RoomLayout.fromJson(Map<String, dynamic> json) => RoomLayout(
    rows: (json['rows'] as num).toInt(),
    seatsPerRow: (json['seatsPerRow'] as num).toInt(),
    vipRows: (json['vipRows'] as List<dynamic>? ?? const []).cast<String>(),
    accessibleSeats: (json['accessibleSeats'] as List<dynamic>? ?? const []).cast<String>(),
  );

  Map<String, dynamic> toJson() => {
    'rows': rows,
    'seatsPerRow': seatsPerRow,
    'vipRows': vipRows,
    'accessibleSeats': accessibleSeats,
  };
}

/// GET /admin/rooms/:id: a room with its cinema and the layout it was generated with.
class AdminRoom {
  const AdminRoom({
    required this.id,
    required this.name,
    required this.format,
    required this.cinema,
    required this.layout,
    this.upcomingShowtimes = 0,
  });

  final int id;
  final String name;
  final RoomFormat format;
  final Cinema cinema;
  final RoomLayout layout;

  /// While > 0 the seat map cannot change (the API answers 409).
  final int upcomingShowtimes;

  bool get layoutLocked => upcomingShowtimes > 0;

  factory AdminRoom.fromJson(Map<String, dynamic> json) => AdminRoom(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    format: RoomFormat.fromApi(json['format'] as String?),
    cinema: Cinema.fromJson(json['cinema'] as Map<String, dynamic>),
    layout: RoomLayout.fromJson(json['layout'] as Map<String, dynamic>),
    upcomingShowtimes: (json['upcomingShowtimes'] as num?)?.toInt() ?? 0,
  );
}

/// A showtime of GET /admin/showtimes: the public one plus its confirmed reservations.
class AdminShowtime {
  const AdminShowtime({required this.showtime, required this.reservationsCount});

  final Showtime showtime;
  final int reservationsCount;

  int get id => showtime.id;

  /// Movie, room and time are locked once someone booked it.
  bool get hasReservations => reservationsCount > 0;

  factory AdminShowtime.fromJson(Map<String, dynamic> json) => AdminShowtime(
    showtime: Showtime.fromJson(json),
    reservationsCount: (json['reservationsCount'] as num?)?.toInt() ?? 0,
  );
}

/// An account of GET /admin/users.
class AdminUser {
  const AdminUser({
    required this.account,
    this.reservationsCount = 0,
    this.reviewsCount = 0,
    this.createdAt,
  });

  final AuthUser account;
  final int reservationsCount;
  final int reviewsCount;
  final DateTime? createdAt;

  int get id => account.id;
  bool get isAdmin => account.isAdmin;

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    account: AuthUser.fromJson(json),
    reservationsCount: (json['reservationsCount'] as num?)?.toInt() ?? 0,
    reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
    createdAt: AuthUser.parseLocal(json['createdAt']),
  );
}

/// A reservation of GET /admin/reservations: the ticket plus who bought it.
class AdminReservation {
  const AdminReservation({required this.reservation, required this.buyerEmail, this.buyerName});

  final Reservation reservation;
  final String buyerEmail;
  final String? buyerName;

  int get id => reservation.id;

  factory AdminReservation.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    return AdminReservation(
      reservation: Reservation.fromJson(json),
      buyerEmail: user['email'] as String? ?? '—',
      buyerName: user['fullName'] as String?,
    );
  }
}

/// A review of GET /admin/reviews: the public one plus the author's email.
class AdminReview {
  const AdminReview({required this.review, required this.authorEmail});

  final Review review;
  final String authorEmail;

  int get id => review.id;

  factory AdminReview.fromJson(Map<String, dynamic> json) => AdminReview(
    review: Review.fromJson(json),
    authorEmail: (json['user'] as Map<String, dynamic>?)?['email'] as String? ?? '—',
  );
}

/// GET /admin/stats.
class AdminStats {
  const AdminStats({
    required this.totals,
    required this.todayShowtimes,
    required this.todayReservations,
    required this.todayRevenue,
    required this.seatsOffered,
    required this.seatsTaken,
    required this.occupancy,
    required this.salesByDay,
    required this.topMovies,
  });

  final Map<String, int> totals;
  final int todayShowtimes;
  final int todayReservations;
  final double todayRevenue;
  final int seatsOffered;
  final int seatsTaken;

  /// 0–1, seats taken / offered in the next 7 days.
  final double occupancy;
  final List<DaySales> salesByDay;
  final List<TopMovie> topMovies;

  int total(String key) => totals[key] ?? 0;

  double get weekRevenue => salesByDay.fold(0, (sum, d) => sum + d.revenue);

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    final today = json['today'] as Map<String, dynamic>;
    final occupancy = json['occupancy'] as Map<String, dynamic>;
    return AdminStats(
      totals: (json['totals'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      ),
      todayShowtimes: (today['showtimes'] as num).toInt(),
      todayReservations: (today['reservations'] as num).toInt(),
      todayRevenue: (today['revenue'] as num).toDouble(),
      seatsOffered: (occupancy['seatsOffered'] as num).toInt(),
      seatsTaken: (occupancy['seatsTaken'] as num).toInt(),
      occupancy: (occupancy['rate'] as num).toDouble(),
      salesByDay: (json['salesByDay'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(DaySales.fromJson)
          .toList(),
      topMovies: (json['topMovies'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(TopMovie.fromJson)
          .toList(),
    );
  }
}

class DaySales {
  const DaySales({required this.date, required this.reservations, required this.revenue});

  final DateTime date;
  final int reservations;
  final double revenue;

  factory DaySales.fromJson(Map<String, dynamic> json) => DaySales(
    date: DateTime.parse(json['date'] as String),
    reservations: (json['reservations'] as num).toInt(),
    revenue: (json['revenue'] as num).toDouble(),
  );
}

class TopMovie {
  const TopMovie({required this.id, required this.title, required this.seats, this.posterUrl});

  final int id;
  final String title;
  final int seats;
  final String? posterUrl;

  factory TopMovie.fromJson(Map<String, dynamic> json) => TopMovie(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String,
    seats: (json['seats'] as num).toInt(),
    posterUrl: json['posterUrl'] as String?,
  );
}
