/// The authenticated account as returned by /auth/login, /auth/register and /auth/me.
class AuthUser {
  const AuthUser({required this.id, required this.email, required this.role, this.fullName});

  final int id;
  final String email;
  final String role;
  final String? fullName;

  bool get isAdmin => role == 'admin';

  /// Name to show in the UI; falls back to the email's local part.
  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName!.trim() : email.split('@').first;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int,
        email: json['email'] as String,
        role: json['role'] as String? ?? 'user',
        fullName: json['fullName'] as String?,
      );

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'role': role, 'fullName': fullName};
}
