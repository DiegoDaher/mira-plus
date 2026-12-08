import '../../auth/models/auth_user.dart';
import '../../movies/models/genre.dart';

/// Language codes accepted by PUT /users/me/preferences.
const profileLanguages = {'es': 'Español', 'en': 'English'};

/// Mexican film ratings (same values as movies.classification).
const profileClassifications = {
  'AA': 'AA · Infantil',
  'A': 'A · Todo público',
  'B': 'B · Adolescentes y adultos',
  'B15': 'B15 · Mayores de 15',
  'C': 'C · Adultos',
  'D': 'D · Adultos (contenido explícito)',
};

class UserPreferences {
  const UserPreferences({
    this.preferredLanguage = 'es',
    this.preferredClassification,
    this.notifyReleases = true,
    this.notifyEvents = true,
    this.favoriteGenres = const [],
  });

  final String preferredLanguage;
  final String? preferredClassification;
  final bool notifyReleases;
  final bool notifyEvents;
  final List<Genre> favoriteGenres;

  Set<int> get favoriteGenreIds => favoriteGenres.map((g) => g.id).toSet();

  factory UserPreferences.fromJson(Map<String, dynamic> json) => UserPreferences(
        preferredLanguage: json['preferredLanguage'] as String? ?? 'es',
        preferredClassification: json['preferredClassification'] as String?,
        notifyReleases: json['notifyReleases'] as bool? ?? true,
        notifyEvents: json['notifyEvents'] as bool? ?? true,
        favoriteGenres: (json['favoriteGenres'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(Genre.fromJson)
            .toList(),
      );

  /// Body for PUT /users/me/preferences.
  Map<String, dynamic> toRequestJson() => {
        'preferredLanguage': preferredLanguage,
        'preferredClassification': preferredClassification,
        'notifyReleases': notifyReleases,
        'notifyEvents': notifyEvents,
        'favoriteGenreIds': favoriteGenreIds.toList(),
      };

  UserPreferences copyWith({
    String? preferredLanguage,
    String? Function()? preferredClassification,
    bool? notifyReleases,
    bool? notifyEvents,
    List<Genre>? favoriteGenres,
  }) =>
      UserPreferences(
        preferredLanguage: preferredLanguage ?? this.preferredLanguage,
        preferredClassification: preferredClassification != null
            ? preferredClassification()
            : this.preferredClassification,
        notifyReleases: notifyReleases ?? this.notifyReleases,
        notifyEvents: notifyEvents ?? this.notifyEvents,
        favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      );

  /// Equal when every editable field matches (genre order is ignored).
  bool sameAs(UserPreferences other) =>
      preferredLanguage == other.preferredLanguage &&
      preferredClassification == other.preferredClassification &&
      notifyReleases == other.notifyReleases &&
      notifyEvents == other.notifyEvents &&
      favoriteGenreIds.length == other.favoriteGenreIds.length &&
      favoriteGenreIds.containsAll(other.favoriteGenreIds);
}

/// Payload of GET /users/me.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.role,
    required this.preferences,
    this.fullName,
    this.avatarUrl,
  });

  final int id;
  final String email;
  final String role;
  final String? fullName;
  final String? avatarUrl;
  final UserPreferences preferences;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as int,
        email: json['email'] as String,
        role: json['role'] as String? ?? 'user',
        fullName: json['fullName'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        preferences: UserPreferences.fromJson(
          json['preferences'] as Map<String, dynamic>? ?? const {},
        ),
      );

  AuthUser toAuthUser() => AuthUser(id: id, email: email, role: role, fullName: fullName);
}
