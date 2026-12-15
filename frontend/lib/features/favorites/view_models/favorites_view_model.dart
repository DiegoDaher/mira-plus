import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/view_models/session_view_model.dart';
import '../../movies/models/movie.dart';
import '../services/favorite_service.dart';

/// App-wide favorites: the hearts in Cartelera, the detail and /favoritos read from here.
///
/// Follows the session: loads when someone logs in and clears on logout.
/// [toggle] is optimistic (the heart changes at once) and rolls back if the API fails.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel(this._service, this._session) {
    _session.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  final FavoriteService _service;
  final SessionViewModel _session;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Movie> movies = const [];

  final Set<int> _ids = {};
  final Set<int> _pending = {};
  int? _userId;
  int _requestId = 0;
  bool _disposed = false;

  bool get isSignedIn => _session.isAuthenticated;
  bool isFavorite(int movieId) => _ids.contains(movieId);

  /// A request for this movie is in flight (the button can show it).
  bool isBusy(int movieId) => _pending.contains(movieId);

  void _onSessionChanged() {
    final userId = _session.isAuthenticated ? _session.user?.id : null;
    if (userId == _userId) return;
    _userId = userId;
    if (userId == null) {
      _requestId++; // drop any response for the previous account
      movies = const [];
      _ids.clear();
      _pending.clear();
      errorMessage = null;
      _set(ViewStatus.initial);
    } else {
      load();
    }
  }

  Future<void> load() async {
    if (!isSignedIn) return;
    final requestId = ++_requestId;
    _set(ViewStatus.loading);
    try {
      final result = await _service.fetchFavorites();
      if (requestId != _requestId) return;
      movies = result;
      _ids
        ..clear()
        ..addAll(result.map((m) => m.id));
      errorMessage = null;
      _set(movies.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  /// Adds or removes [movie]. Returns an error message to show, or `null` if it worked.
  Future<String?> toggle(Movie movie) async {
    if (!isSignedIn) return 'Inicia sesión para guardar favoritos.';
    if (_pending.contains(movie.id)) return null;

    final adding = !_ids.contains(movie.id);
    final before = movies;
    _pending.add(movie.id);
    _apply(movie, adding: adding);

    try {
      adding ? await _service.add(movie.id) : await _service.remove(movie.id);
      return null;
    } on ApiException catch (e) {
      // 409 on add / 404 on remove: the server already has the state we wanted.
      if ((adding && e.isConflict) || (!adding && e.isNotFound)) return null;
      movies = before;
      _ids
        ..clear()
        ..addAll(before.map((m) => m.id));
      _set(_statusFor(movies));
      return e.message;
    } finally {
      _pending.remove(movie.id);
      if (!_disposed) notifyListeners();
    }
  }

  void _apply(Movie movie, {required bool adding}) {
    if (adding) {
      _ids.add(movie.id);
      movies = [movie, ...movies];
    } else {
      _ids.remove(movie.id);
      movies = movies.where((m) => m.id != movie.id).toList();
    }
    _set(_statusFor(movies));
  }

  ViewStatus _statusFor(List<Movie> list) {
    // Keep loading/error untouched; only switch between ready and empty.
    if (status != ViewStatus.ready && status != ViewStatus.empty) return status;
    return list.isEmpty ? ViewStatus.empty : ViewStatus.ready;
  }

  void _set(ViewStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
