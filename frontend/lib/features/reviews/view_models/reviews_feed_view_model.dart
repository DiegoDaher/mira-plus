import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../movies/models/movie.dart';
import '../../movies/services/movie_service.dart';
import '../models/review.dart';
import '../services/review_service.dart';

/// /resenas: public community feed, newest first, filterable by movie.
class ReviewsFeedViewModel extends ChangeNotifier {
  ReviewsFeedViewModel(this._service, this._movies, {this.pageSize = 12});

  final ReviewService _service;
  final MovieService _movies;
  final int pageSize;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Review> reviews = const [];
  int total = 0;
  bool hasMore = false;
  bool loadingMore = false;
  int _page = 1;

  /// Options for the movie filter (empty if they could not be loaded).
  List<Movie> movieOptions = const [];
  int? movieId;

  int _requestId = 0;
  bool _disposed = false;

  Future<void> init() async {
    await Future.wait([load(), _loadMovieOptions()]);
  }

  Future<void> _loadMovieOptions() async {
    try {
      final page = await _movies.fetchMovies();
      movieOptions = [...page.items]..sort((a, b) => a.title.compareTo(b.title));
      _notify();
    } on ApiException {
      // The feed still works without the filter.
    }
  }

  Future<void> load() async {
    final requestId = ++_requestId;
    _setStatus(ViewStatus.loading);
    try {
      final page = await _service.fetchReviews(movieId: movieId, perPage: pageSize);
      if (requestId != _requestId) return;
      reviews = page.items;
      total = page.total;
      _page = page.currentPage;
      hasMore = page.hasMore;
      errorMessage = null;
      _setStatus(reviews.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _setStatus(ViewStatus.error);
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || loadingMore) return;
    final requestId = _requestId;
    loadingMore = true;
    _notify();
    try {
      final page = await _service.fetchReviews(movieId: movieId, page: _page + 1, perPage: pageSize);
      if (requestId != _requestId) return; // the filter changed meanwhile
      final known = reviews.map((r) => r.id).toSet();
      reviews = [...reviews, ...page.items.where((r) => !known.contains(r.id))];
      total = page.total;
      _page = page.currentPage;
      hasMore = page.hasMore;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } finally {
      loadingMore = false;
      _notify();
    }
  }

  void setMovie(int? id) {
    movieId = id;
    load();
  }

  /// Deletes a review (yours, or any if you are admin). Returns an error message or null.
  Future<String?> remove(Review review) async {
    try {
      await _service.delete(review.id);
      reviews = reviews.where((r) => r.id != review.id).toList();
      total = total > 0 ? total - 1 : 0;
      _setStatus(reviews.isEmpty ? ViewStatus.empty : ViewStatus.ready);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void _setStatus(ViewStatus value) {
    status = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
