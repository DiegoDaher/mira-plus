import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/view_models/session_view_model.dart';
import '../models/review.dart';
import '../services/review_service.dart';

/// Reviews block of the movie detail: list, "your review" form, edit and delete.
///
/// One review per user and movie: [myReview] decides between "publish" and "edit".
/// [onChanged] lets the detail re-read the community score after a change.
class MovieReviewsViewModel extends ChangeNotifier {
  MovieReviewsViewModel(
    this._service,
    this._session,
    this.movieId, {
    this.onChanged,
    this.pageSize = 10,
  }) : _userId = _session.isAuthenticated ? _session.user?.id : null {
    _session.addListener(_onSessionChanged);
  }

  final ReviewService _service;
  final SessionViewModel _session;
  final int movieId;
  final VoidCallback? onChanged;
  final int pageSize;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Review> reviews = const [];
  int total = 0;
  int _page = 1;
  bool hasMore = false;
  bool loadingMore = false;

  /// The logged-in user's review of this movie, if any.
  Review? myReview;
  bool editing = false;
  bool submitting = false;
  String? formError;
  Map<String, String> fieldErrors = const {};

  int? _userId;
  int _requestId = 0;
  bool _disposed = false;

  bool get isSignedIn => _session.isAuthenticated;
  int? get currentUserId => _userId;

  /// The form is visible when signed in and there is no review yet, or while editing.
  bool get showForm => isSignedIn && (myReview == null || editing);

  void _onSessionChanged() {
    final userId = _session.isAuthenticated ? _session.user?.id : null;
    if (userId == _userId) return;
    _userId = userId;
    load();
  }

  Future<void> load() async {
    final requestId = ++_requestId;
    _setStatus(ViewStatus.loading);
    try {
      final userId = _userId;
      final results = await Future.wait([
        _service.fetchReviews(movieId: movieId, perPage: pageSize),
        if (userId != null) _service.fetchReviews(movieId: movieId, userId: userId, perPage: 1),
      ]);
      if (requestId != _requestId) return;
      final page = results.first;
      reviews = page.items;
      total = page.total;
      _page = page.currentPage;
      hasMore = page.hasMore;
      myReview = results.length > 1 && results[1].items.isNotEmpty ? results[1].items.first : null;
      editing = false;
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
    loadingMore = true;
    _notify();
    try {
      final page = await _service.fetchReviews(movieId: movieId, page: _page + 1, perPage: pageSize);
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

  void startEditing() {
    editing = true;
    formError = null;
    fieldErrors = const {};
    _notify();
  }

  void cancelEditing() {
    editing = false;
    formError = null;
    fieldErrors = const {};
    _notify();
  }

  /// Publishes a new review or saves the edit. Returns true when it worked.
  Future<bool> submit({required int rating, required String comment}) async {
    final errors = validate(rating: rating, comment: comment);
    fieldErrors = errors;
    formError = null;
    if (errors.isNotEmpty) {
      _notify();
      return false;
    }

    submitting = true;
    _notify();
    try {
      final text = comment.trim();
      final current = myReview;
      final saved = current == null
          ? await _service.create(movieId: movieId, rating: rating, comment: text)
          : await _service.update(current.id, rating: rating, comment: text);
      myReview = saved;
      editing = false;
      if (current == null) {
        reviews = [saved, ...reviews];
        total++;
      } else {
        reviews = [for (final r in reviews) r.id == saved.id ? saved : r];
      }
      if (status == ViewStatus.empty) status = ViewStatus.ready;
      onChanged?.call();
      return true;
    } on ApiException catch (e) {
      if (e.isConflict) {
        // Already reviewed (another tab?): load it so the form switches to "edit".
        formError = e.message;
        await load();
      } else if (e.isValidation) {
        fieldErrors = {for (final f in e.errors) if (f.field != null) f.field!: _fieldMessage(f.field!)};
        formError = fieldErrors.isEmpty ? e.message : null;
      } else {
        formError = e.message;
      }
      return false;
    } finally {
      submitting = false;
      _notify();
    }
  }

  /// Deletes your review. Returns an error message, or null when it worked.
  Future<String?> removeMine() async {
    final current = myReview;
    if (current == null) return null;
    submitting = true;
    _notify();
    try {
      await _service.delete(current.id);
      myReview = null;
      editing = false;
      reviews = reviews.where((r) => r.id != current.id).toList();
      total = total > 0 ? total - 1 : 0;
      if (reviews.isEmpty) status = ViewStatus.empty;
      onChanged?.call();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } finally {
      submitting = false;
      _notify();
    }
  }

  /// Same rules as the API validator, so most mistakes never leave the device.
  static Map<String, String> validate({required int rating, required String comment}) {
    final length = comment.trim().length;
    return {
      if (rating < Review.minRating || rating > Review.maxRating) 'rating': _fieldMessage('rating'),
      if (length < Review.minComment || length > Review.maxComment) 'comment': _fieldMessage('comment'),
    };
  }

  static String _fieldMessage(String field) => switch (field) {
        'rating' => 'Elige de 1 a 5 estrellas.',
        'comment' => 'Escribe entre ${Review.minComment} y ${Review.maxComment} caracteres.',
        _ => 'Revisa este dato.',
      };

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
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
