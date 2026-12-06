import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/models/auth_user.dart';
import '../../movies/models/genre.dart';
import '../../movies/services/movie_service.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';

/// Profile screen state: account data, editable preferences and password change.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._profiles, this._movies, {this.onAccountChanged});

  final ProfileService _profiles;
  final MovieService _movies;

  /// Lets the session (sidebar, top bar) show the new name right away.
  final void Function(AuthUser user)? onAccountChanged;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  UserProfile? profile;
  List<Genre> genres = const [];

  /// Preferences being edited; saved with [savePreferences].
  UserPreferences draft = const UserPreferences();
  bool savingPreferences = false;
  String? preferencesError;

  bool savingName = false;

  bool changingPassword = false;
  String? passwordError;
  Map<String, String> passwordFieldErrors = const {};

  bool _disposed = false;

  bool get hasUnsavedChanges => profile != null && !draft.sameAs(profile!.preferences);

  Future<void> load() async {
    _set(() => status = ViewStatus.loading);
    try {
      final results = await Future.wait([_profiles.fetchProfile(), _movies.fetchGenres()]);
      _apply(results[0] as UserProfile);
      genres = results[1] as List<Genre>;
      errorMessage = null;
      _set(() => status = ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.message;
      _set(() => status = ViewStatus.error);
    }
  }

  // --- Preferences -------------------------------------------------------

  void toggleGenre(Genre genre) {
    final selected = draft.favoriteGenres.contains(genre);
    _set(() => draft = draft.copyWith(
          favoriteGenres: selected
              ? draft.favoriteGenres.where((g) => g != genre).toList()
              : [...draft.favoriteGenres, genre],
        ));
  }

  void setLanguage(String code) => _set(() => draft = draft.copyWith(preferredLanguage: code));

  void setClassification(String? code) =>
      _set(() => draft = draft.copyWith(preferredClassification: () => code));

  void setNotifyReleases(bool value) => _set(() => draft = draft.copyWith(notifyReleases: value));

  void setNotifyEvents(bool value) => _set(() => draft = draft.copyWith(notifyEvents: value));

  void discardChanges() => _set(() {
        draft = profile!.preferences;
        preferencesError = null;
      });

  Future<bool> savePreferences() async {
    _set(() {
      savingPreferences = true;
      preferencesError = null;
    });
    try {
      _apply(await _profiles.updatePreferences(draft));
      return true;
    } on ApiException catch (e) {
      preferencesError = e.message;
      return false;
    } finally {
      _set(() => savingPreferences = false);
    }
  }

  // --- Account -----------------------------------------------------------

  /// Returns null on success, or the error message.
  Future<String?> saveName(String fullName) async {
    _set(() => savingName = true);
    try {
      final updated = await _profiles.updateName(fullName);
      profile = updated;
      onAccountChanged?.call(updated.toAuthUser());
      return null;
    } on ApiException catch (e) {
      return e.errors.isNotEmpty ? e.errors.first.message : e.message;
    } finally {
      _set(() => savingName = false);
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    _set(() {
      changingPassword = true;
      passwordError = null;
      passwordFieldErrors = const {};
    });
    try {
      await _profiles.changePassword(
        currentPassword: currentPassword,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      return true;
    } on ApiException catch (e) {
      passwordFieldErrors = {
        for (final err in e.errors)
          if (err.field != null) err.field!: err.message,
      };
      passwordError = passwordFieldErrors.isEmpty ? e.message : null;
      return false;
    } finally {
      _set(() => changingPassword = false);
    }
  }

  void _apply(UserProfile value) {
    profile = value;
    draft = value.preferences;
  }

  void _set(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
