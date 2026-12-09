import '../../cinemas/models/cinema.dart';

/// Audio of a showtime (`showtimes.language`).
enum ShowtimeLanguage {
  sub('sub', 'Subtitulada', 'SUB'),
  dub('dub', 'Doblada', 'ESP');

  const ShowtimeLanguage(this.apiValue, this.label, this.short);

  final String apiValue;
  final String label;
  final String short;

  static ShowtimeLanguage fromApi(String? value) =>
      values.firstWhere((l) => l.apiValue == value, orElse: () => ShowtimeLanguage.sub);
}

/// The movie fields a showtime embeds.
class ShowtimeMovie {
  const ShowtimeMovie({
    required this.id,
    required this.title,
    this.posterUrl,
    this.classification,
    this.durationMin,
  });

  final int id;
  final String title;
  final String? posterUrl;
  final String? classification;
  final int? durationMin;

  factory ShowtimeMovie.fromJson(Map<String, dynamic> json) => ShowtimeMovie(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String,
    posterUrl: json['posterUrl'] as String?,
    classification: json['classification'] as String?,
    durationMin: (json['durationMin'] as num?)?.toInt(),
  );
}

/// A screening (GET /showtimes). Dates are converted to local time.
class Showtime {
  const Showtime({
    required this.id,
    required this.startsAt,
    required this.price,
    required this.language,
    required this.movie,
    required this.room,
    required this.cinema,
    this.endsAt,
    this.seatsTotal,
    this.seatsAvailable,
  });

  /// Below this many free seats the chip warns "últimos lugares".
  static const lowSeats = 15;

  final int id;
  final DateTime startsAt;
  final DateTime? endsAt;
  final double price;
  final ShowtimeLanguage language;
  final ShowtimeMovie movie;
  final Room room;
  final Cinema cinema;
  final int? seatsTotal;
  final int? seatsAvailable;

  bool get soldOut => seatsAvailable == 0;
  bool get almostFull => !soldOut && (seatsAvailable ?? lowSeats) < lowSeats;

  String get priceLabel => formatMxn(price);

  static DateTime _date(Object? v) => DateTime.parse(v as String).toLocal();

  factory Showtime.fromJson(Map<String, dynamic> json) {
    final room = json['room'] as Map<String, dynamic>;
    return Showtime(
      id: (json['id'] as num).toInt(),
      startsAt: _date(json['startsAt']),
      endsAt: json['endsAt'] == null ? null : _date(json['endsAt']),
      price: (json['price'] as num).toDouble(),
      language: ShowtimeLanguage.fromApi(json['language'] as String?),
      movie: ShowtimeMovie.fromJson(json['movie'] as Map<String, dynamic>),
      room: Room.fromJson(room),
      cinema: Cinema.fromJson(room['cinema'] as Map<String, dynamic>),
      seatsTotal: (json['seatsTotal'] as num?)?.toInt(),
      seatsAvailable: (json['seatsAvailable'] as num?)?.toInt(),
    );
  }
}

/// "$75" or "$75.50".
String formatMxn(double amount) =>
    amount == amount.roundToDouble() ? '\$${amount.toInt()}' : '\$${amount.toStringAsFixed(2)}';
