/// The authenticated account as returned by /auth/login, /auth/register and /auth/me.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.role,
    this.fullName,
    this.lastLoginAt,
  });

  final int id;
  final String email;
  final String role;
  final String? fullName;

  /// Último inicio de sesión, en hora local.
  final DateTime? lastLoginAt;

  bool get isAdmin => role == 'admin';

  /// Name to show in the UI; falls back to the email's local part.
  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName!.trim() : email.split('@').first;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int,
        email: json['email'] as String,
        role: json['role'] as String? ?? 'user',
        fullName: json['fullName'] as String?,
        lastLoginAt: parseLocal(json['lastLoginAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'role': role,
        'fullName': fullName,
        'lastLoginAt': lastLoginAt?.toUtc().toIso8601String(),
      };

  /// ISO en UTC de la API → hora local (null si no viene).
  static DateTime? parseLocal(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;
}

/// Resultado de POST /auth/login: la cuenta y su acceso anterior.
class LoginResult {
  const LoginResult({required this.user, this.previousLoginAt});

  final AuthUser user;

  /// Último acceso antes de este login (null en el primero).
  final DateTime? previousLoginAt;
}
