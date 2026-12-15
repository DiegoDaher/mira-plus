import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/movie.dart';
import '../services/movie_service.dart';

/// Upcoming releases (GET /movies?upcoming=true), soonest first.
class UpcomingViewModel extends ChangeNotifier {
  UpcomingViewModel(this._service);

  final MovieService _service;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Movie> movies = const [];
  bool _disposed = false;

  /// The closest release, shown big at the top.
  Movie? get next => movies.isEmpty ? null : movies.first;

  /// Everything after [next].
  List<Movie> get later => movies.length <= 1 ? const [] : movies.sublist(1);

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      final page = await _service.fetchMovies(upcoming: true);
      movies = page.items;
      errorMessage = null;
      _set(movies.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  void _set(ViewStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
