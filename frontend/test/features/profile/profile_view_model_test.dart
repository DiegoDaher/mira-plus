import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/auth/models/auth_user.dart';
import 'package:mira_plus/features/movies/models/genre.dart';
import 'package:mira_plus/features/movies/models/movie.dart';
import 'package:mira_plus/features/movies/services/movie_service.dart';
import 'package:mira_plus/features/profile/models/user_profile.dart';
import 'package:mira_plus/features/profile/services/profile_service.dart';
import 'package:mira_plus/features/profile/view_models/profile_view_model.dart';

const _drama = Genre(id: 4, name: 'Drama', slug: 'drama');
const _anim = Genre(id: 2, name: 'Animación', slug: 'animacion');

final profileJson = <String, dynamic>{
  'id': 7,
  'fullName': 'Ana',
  'email': 'ana@mira.test',
  'role': 'user',
  'avatarUrl': null,
  'preferences': {
    'preferredLanguage': 'es',
    'preferredClassification': null,
    'notifyReleases': true,
    'notifyEvents': true,
    'favoriteGenres': [
      {'id': 4, 'name': 'Drama', 'slug': 'drama'},
    ],
  },
};

class FakeProfileService implements ProfileService {
  UserProfile profile = UserProfile.fromJson(profileJson);
  UserPreferences? lastSaved;
  ApiException? failWith;

  @override
  Future<UserProfile> fetchProfile() async {
    if (failWith != null) throw failWith!;
    return profile;
  }

  @override
  Future<UserProfile> updatePreferences(UserPreferences preferences) async {
    if (failWith != null) throw failWith!;
    lastSaved = preferences;
    return profile = UserProfile.fromJson({
      ...profileJson,
      'preferences': {
        ...preferences.toRequestJson(),
        'favoriteGenres': preferences.favoriteGenres.map((g) => g.toJson()).toList(),
      },
    });
  }

  @override
  Future<UserProfile> updateName(String fullName) async {
    if (failWith != null) throw failWith!;
    return profile = UserProfile.fromJson({...profileJson, 'fullName': fullName});
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (failWith != null) throw failWith!;
  }
}

class FakeGenres implements MovieService {
  @override
  Future<List<Genre>> fetchGenres() async => const [_anim, _drama];

  @override
  Future<Movie> fetchMovie(int id) => throw UnimplementedError();

  @override
  Future<PagedResult<Movie>> fetchMovies({
    String? query,
    String? genreSlug,
    int? year,
    bool? upcoming,
    int page = 1,
  }) =>
      throw UnimplementedError();
}

void main() {
  late FakeProfileService service;
  late ProfileViewModel vm;
  AuthUser? notified;

  setUp(() {
    service = FakeProfileService();
    notified = null;
    vm = ProfileViewModel(service, FakeGenres(), onAccountChanged: (u) => notified = u);
  });

  tearDown(() => vm.dispose());

  test('UserProfile.fromJson reads preferences and favorite genres', () {
    final profile = UserProfile.fromJson(profileJson);
    expect(profile.preferences.favoriteGenreIds, {4});
    expect(profile.preferences.toRequestJson()['favoriteGenreIds'], [4]);
  });

  test('load fetches profile and the genre catalogue', () async {
    await vm.load();
    expect(vm.status, ViewStatus.ready);
    expect(vm.genres, hasLength(2));
    expect(vm.hasUnsavedChanges, isFalse);
  });

  test('load error is exposed', () async {
    service.failWith = const ApiException('Sin conexión');
    await vm.load();
    expect(vm.status, ViewStatus.error);
    expect(vm.errorMessage, 'Sin conexión');
  });

  test('editing marks changes and discard restores them', () async {
    await vm.load();
    vm
      ..toggleGenre(_anim)
      ..setClassification('B15');
    expect(vm.hasUnsavedChanges, isTrue);

    vm.discardChanges();
    expect(vm.hasUnsavedChanges, isFalse);
    expect(vm.draft.preferredClassification, isNull);
  });

  test('toggling a genre twice leaves no changes', () async {
    await vm.load();
    vm
      ..toggleGenre(_drama)
      ..toggleGenre(_drama);
    expect(vm.hasUnsavedChanges, isFalse);
  });

  test('savePreferences sends the draft and clears the dirty flag', () async {
    await vm.load();
    vm
      ..toggleGenre(_anim)
      ..setLanguage('en')
      ..setNotifyEvents(false);

    expect(await vm.savePreferences(), isTrue);
    expect(service.lastSaved?.favoriteGenreIds, {4, 2});
    expect(service.lastSaved?.preferredLanguage, 'en');
    expect(vm.hasUnsavedChanges, isFalse);
    expect(vm.profile?.preferences.notifyEvents, isFalse);
  });

  test('saveName updates the session user', () async {
    await vm.load();
    expect(await vm.saveName('Ana María'), isNull);
    expect(notified?.displayName, 'Ana María');
  });

  test('changePassword maps field errors', () async {
    await vm.load();
    service.failWith = const ApiException(
      'Los datos enviados no son válidos',
      statusCode: 422,
      errors: [FieldError(field: 'currentPassword', message: 'La contraseña actual no es correcta')],
    );
    final ok = await vm.changePassword(
      currentPassword: 'x',
      password: 'Nueva1234!',
      passwordConfirmation: 'Nueva1234!',
    );
    expect(ok, isFalse);
    expect(vm.passwordFieldErrors['currentPassword'], isNotNull);
    expect(vm.passwordError, isNull);
  });
}
