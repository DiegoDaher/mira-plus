import 'genre.dart';

class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.slug,
    required this.synopsis,
    required this.year,
    required this.durationMin,
    required this.isUpcoming,
    this.classification,
    this.rating,
    this.posterUrl,
    this.backdropUrl,
    this.trailerUrl,
    this.releaseDate,
    this.genres = const [],
    this.reviewsCount,
    this.reviewsAvg,
  });

  final int id;
  final String title;
  final String slug;
  final String synopsis;
  final int year;
  final int durationMin;
  final String? classification;
  final double? rating;
  final String? posterUrl;
  final String? backdropUrl;

  /// YouTube link stored by the API. The app only opens it.
  final String? trailerUrl;
  final DateTime? releaseDate;
  final bool isUpcoming;
  final List<Genre> genres;

  /// Community score, only in GET /movies/:id. `reviewsAvg` is 1–5 and null without reviews.
  final int? reviewsCount;
  final double? reviewsAvg;

  /// Image for wide banners; falls back to the poster.
  String? get heroImageUrl => backdropUrl ?? posterUrl;

  /// True while the release date is still ahead of [now].
  bool isUnreleased([DateTime? now]) =>
      releaseDate != null && releaseDate!.isAfter(now ?? DateTime.now());

  String get primaryGenre => genres.isEmpty ? 'Sin género' : genres.first.name;

  String get durationLabel {
    final h = durationMin ~/ 60;
    final m = durationMin % 60;
    return h == 0 ? '$m min' : '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  factory Movie.fromJson(Map<String, dynamic> json) => Movie(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        slug: json['slug'] as String,
        synopsis: json['synopsis'] as String? ?? '',
        year: (json['year'] as num).toInt(),
        durationMin: (json['durationMin'] as num?)?.toInt() ?? 0,
        classification: json['classification'] as String?,
        rating: (json['rating'] as num?)?.toDouble(),
        posterUrl: json['posterUrl'] as String?,
        backdropUrl: json['backdropUrl'] as String?,
        trailerUrl: json['trailerUrl'] as String?,
        releaseDate: json['releaseDate'] == null
            ? null
            : DateTime.tryParse(json['releaseDate'] as String),
        isUpcoming: json['isUpcoming'] as bool? ?? false,
        genres: (json['genres'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(Genre.fromJson)
            .toList(),
        reviewsCount: (json['reviewsCount'] as num?)?.toInt(),
        reviewsAvg: (json['reviewsAvg'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'slug': slug,
        'synopsis': synopsis,
        'year': year,
        'durationMin': durationMin,
        'classification': classification,
        'rating': rating,
        'posterUrl': posterUrl,
        'backdropUrl': backdropUrl,
        'trailerUrl': trailerUrl,
        'releaseDate': releaseDate?.toIso8601String().substring(0, 10),
        'isUpcoming': isUpcoming,
        'genres': genres.map((g) => g.toJson()).toList(),
      };
}
