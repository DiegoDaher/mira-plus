import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/movie.dart';
import '../services/movie_service.dart';

class MovieDetailViewModel extends ChangeNotifier {
  MovieDetailViewModel(this._service, this.movieId);

  final MovieService _service;
  final int movieId;

  ViewStatus status = ViewStatus.initial;
  Movie? movie;
  String? errorMessage;
  bool _disposed = false;

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      movie = await _service.fetchMovie(movieId);
      errorMessage = null;
      _set(ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.isNotFound ? 'Esta película no existe o fue eliminada.' : e.message;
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
