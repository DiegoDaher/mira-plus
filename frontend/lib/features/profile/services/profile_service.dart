import '../../../core/api/api_client.dart';
import '../models/user_profile.dart';

/// Talks to /users/me. Requires a session (the ApiClient adds the token).
class ProfileService {
  ProfileService(this._api);

  final ApiClient _api;

  Future<UserProfile> fetchProfile() async => _parse(await _api.get('/users/me'));

  Future<UserProfile> updateName(String fullName) async =>
      _parse(await _api.patch('/users/me', body: {'fullName': fullName.trim()}));

  Future<UserProfile> updatePreferences(UserPreferences preferences) async =>
      _parse(await _api.put('/users/me/preferences', body: preferences.toRequestJson()));

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) =>
      _api.patch('/users/me/password', body: {
        'currentPassword': currentPassword,
        'password': password,
        'passwordConfirmation': passwordConfirmation,
      });

  UserProfile _parse(dynamic json) =>
      UserProfile.fromJson((json as Map<String, dynamic>)['data'] as Map<String, dynamic>);
}
