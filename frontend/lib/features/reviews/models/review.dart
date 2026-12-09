/// A community review as returned by /reviews (author and movie embedded).
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.author,
    required this.movie,
    this.updatedAt,
  });

  static const minRating = 1;
  static const maxRating = 5;
  static const minComment = 3;
  static const maxComment = 1000;

  final int id;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final ReviewAuthor author;
  final ReviewMovie movie;

  bool get wasEdited => updatedAt != null && updatedAt!.difference(createdAt).inSeconds > 1;

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: (json['id'] as num).toInt(),
        rating: (json['rating'] as num).toInt(),
        comment: json['comment'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        updatedAt:
            json['updatedAt'] == null ? null : DateTime.tryParse(json['updatedAt'] as String)?.toLocal(),
        author: ReviewAuthor.fromJson(json['user'] as Map<String, dynamic>),
        movie: ReviewMovie.fromJson(json['movie'] as Map<String, dynamic>),
      );
}

/// Public data of the author (the API never sends the email).
class ReviewAuthor {
  const ReviewAuthor({required this.id, this.fullName, this.avatarUrl});

  final int id;
  final String? fullName;
  final String? avatarUrl;

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName!.trim() : 'Usuario Mira+';

  String get initial => String.fromCharCode(displayName.runes.first).toUpperCase();

  factory ReviewAuthor.fromJson(Map<String, dynamic> json) => ReviewAuthor(
        id: (json['id'] as num).toInt(),
        fullName: json['fullName'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
      );
}

class ReviewMovie {
  const ReviewMovie({required this.id, required this.title, this.posterUrl});

  final int id;
  final String title;
  final String? posterUrl;

  factory ReviewMovie.fromJson(Map<String, dynamic> json) => ReviewMovie(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        posterUrl: json['posterUrl'] as String?,
      );
}
