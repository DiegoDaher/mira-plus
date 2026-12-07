import 'package:material_ui/material_ui.dart';

import '../../movies/models/movie.dart';

/// The four kinds of event the API knows (`type` column).
enum EventType {
  festival('festival', 'Festival', Icons.celebration_outlined),
  premiere('premiere', 'Premiere', Icons.star_outline),
  marathon('marathon', 'Maratón', Icons.timelapse_outlined),
  specialScreening('special_screening', 'Función especial', Icons.auto_awesome_outlined);

  const EventType(this.apiValue, this.label, this.icon);

  final String apiValue;
  final String label;
  final IconData icon;

  static EventType fromApi(String value) =>
      values.firstWhere((t) => t.apiValue == value, orElse: () => EventType.specialScreening);
}

class Cinema {
  const Cinema({required this.id, required this.name, required this.slug, this.address, this.city});

  final int id;
  final String name;
  final String slug;
  final String? address;
  final String? city;

  factory Cinema.fromJson(Map<String, dynamic> json) => Cinema(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        slug: json['slug'] as String,
        address: json['address'] as String?,
        city: json['city'] as String?,
      );
}

/// Payload of /events and /events/:id. Dates are converted to local time.
class CinemaEvent {
  const CinemaEvent({
    required this.id,
    required this.title,
    required this.slug,
    required this.type,
    required this.description,
    required this.startsAt,
    this.endsAt,
    this.posterUrl,
    this.price,
    this.capacity,
    this.cinema,
    this.movies = const [],
    this.moviesCount,
  });

  final int id;
  final String title;
  final String slug;
  final EventType type;
  final String description;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? posterUrl;
  final double? price;
  final int? capacity;
  final Cinema? cinema;

  /// Only filled by the detail endpoint, in screening order.
  final List<Movie> movies;

  /// Only filled by the list endpoint.
  final int? moviesCount;

  bool get isFree => price == null || price == 0;

  bool isHappening([DateTime? now]) {
    final t = now ?? DateTime.now();
    return !startsAt.isAfter(t) && (endsAt ?? startsAt).isAfter(t);
  }

  String get priceLabel {
    if (isFree) return 'Entrada libre';
    final p = price!;
    return p == p.roundToDouble() ? '\$${p.toInt()} MXN' : '\$${p.toStringAsFixed(2)} MXN';
  }

  int get movieTotal => moviesCount ?? movies.length;

  static DateTime _date(Object? v) => DateTime.parse(v as String).toLocal();

  factory CinemaEvent.fromJson(Map<String, dynamic> json) => CinemaEvent(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        slug: json['slug'] as String,
        type: EventType.fromApi(json['type'] as String),
        description: json['description'] as String? ?? '',
        startsAt: _date(json['startsAt']),
        endsAt: json['endsAt'] == null ? null : _date(json['endsAt']),
        posterUrl: json['posterUrl'] as String?,
        price: (json['price'] as num?)?.toDouble(),
        capacity: (json['capacity'] as num?)?.toInt(),
        cinema: json['cinema'] == null
            ? null
            : Cinema.fromJson(json['cinema'] as Map<String, dynamic>),
        movies: (json['movies'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(Movie.fromJson)
            .toList(),
        moviesCount: (json['moviesCount'] as num?)?.toInt(),
      );
}
