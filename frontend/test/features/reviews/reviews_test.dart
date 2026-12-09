import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/api_exception.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/core/utils/view_status.dart';
import 'package:mira_plus/features/auth/view_models/session_view_model.dart';
import 'package:mira_plus/features/reviews/models/review.dart';
import 'package:mira_plus/features/reviews/services/review_service.dart';
import 'package:mira_plus/features/reviews/view_models/movie_reviews_view_model.dart';
import 'package:mira_plus/features/reviews/view_models/reviews_feed_view_model.dart';

import '../auth/session_view_model_test.dart' show FakeAuthService;
import '../favorites/favorites_view_model_test.dart' show settle, signedIn;
import '../movies/catalog_view_model_test.dart' show FakeMovieService;

/// The logged-in user of `signedIn()` has id 1.
Map<String, dynamic> reviewJson({
  int id = 10,
  int userId = 2,
  int movieId = 2,
  int rating = 4,
  String comment = 'Muy buena',
  String name = 'Luis',
}) =>
    {
      'id': id,
      'userId': userId,
      'movieId': movieId,
      'rating': rating,
      'comment': comment,
      'createdAt': '2026-12-01T20:00:00.000+00:00',
      'updatedAt': '2026-12-01T20:00:00.000+00:00',
      'user': {'id': userId, 'fullName': name, 'avatarUrl': null},
      'movie': {'id': movieId, 'title': 'Coco', 'posterUrl': null},
    };

class FakeReviewService implements ReviewService {
  List<Review> stored = [Review.fromJson(reviewJson())];
  ApiException? failWith;
  int perPageServed = 50;
  final List<String> calls = [];

  @override
  Future<PagedResult<Review>> fetchReviews({int? movieId, int? userId, int page = 1, int? perPage}) async {
    if (failWith != null) throw failWith!;
    final all = stored
        .where((r) => movieId == null || r.movie.id == movieId)
        .where((r) => userId == null || r.author.id == userId)
        .toList();
    final size = perPage ?? perPageServed;
    final items = all.skip((page - 1) * size).take(size).toList();
    final last = all.isEmpty ? 1 : ((all.length - 1) ~/ size) + 1;
    return PagedResult(items: items, total: all.length, currentPage: page, lastPage: last);
  }

  @override
  Future<Review> create({required int movieId, required int rating, required String comment}) async {
    calls.add('create $rating');
    if (failWith != null) throw failWith!;
    final review = Review.fromJson(
      reviewJson(id: 99, userId: 1, movieId: movieId, rating: rating, comment: comment, name: 'Ana'),
    );
    stored = [review, ...stored];
    return review;
  }

  @override
  Future<Review> update(int id, {int? rating, String? comment}) async {
    calls.add('update $id');
    if (failWith != null) throw failWith!;
    final old = stored.firstWhere((r) => r.id == id);
    final review = Review.fromJson(reviewJson(
      id: id,
      userId: old.author.id,
      movieId: old.movie.id,
      rating: rating ?? old.rating,
      comment: comment ?? old.comment,
      name: old.author.displayName,
    ));
    stored = [for (final r in stored) r.id == id ? review : r];
    return review;
  }

  @override
  Future<void> delete(int id) async {
    calls.add('delete $id');
    if (failWith != null) throw failWith!;
    stored = stored.where((r) => r.id != id).toList();
  }
}

void main() {
  group('Review model', () {
    test('parses author and movie, never needs an email', () {
      final review = Review.fromJson(reviewJson());
      expect(review.author.displayName, 'Luis');
      expect(review.author.initial, 'L');
      expect(review.movie.title, 'Coco');
      expect(review.wasEdited, isFalse);
    });
  });

  group('MovieReviewsViewModel', () {
    late FakeReviewService service;
    var changes = 0;

    setUp(() {
      service = FakeReviewService();
      changes = 0;
    });

    test('guest sees the list but no form', () async {
      final session = SessionViewModel(FakeAuthService());
      await session.restore();
      final vm = MovieReviewsViewModel(service, session, 2);
      await vm.load();

      expect(vm.status, ViewStatus.ready);
      expect(vm.reviews, hasLength(1));
      expect(vm.isSignedIn, isFalse);
      expect(vm.showForm, isFalse);
    });

    test('validates rating and comment before calling the API', () async {
      final vm = MovieReviewsViewModel(service, await signedIn(), 2);
      await settle();
      await vm.load();

      expect(await vm.submit(rating: 0, comment: 'ok'), isFalse);
      expect(vm.fieldErrors.keys, containsAll(['rating', 'comment']));
      expect(service.calls, isEmpty);
    });

    test('publish → becomes my review → edit → delete, notifying the detail', () async {
      final vm = MovieReviewsViewModel(service, await signedIn(), 2, onChanged: () => changes++);
      await settle();
      await vm.load();
      expect(vm.showForm, isTrue);

      expect(await vm.submit(rating: 5, comment: '  Preciosa  '), isTrue);
      expect(vm.myReview?.comment, 'Preciosa');
      expect(vm.reviews.first.id, 99);
      expect(vm.total, 2);
      expect(vm.showForm, isFalse);

      vm.startEditing();
      expect(vm.showForm, isTrue);
      expect(await vm.submit(rating: 3, comment: 'Preciosa, pero larga'), isTrue);
      expect(vm.myReview?.rating, 3);
      expect(vm.editing, isFalse);

      expect(await vm.removeMine(), isNull);
      expect(vm.myReview, isNull);
      expect(vm.total, 1);
      expect(changes, 3);
      expect(service.calls, ['create 5', 'update 99', 'delete 99']);
    });

    test('finds my existing review on load', () async {
      service.stored = [...service.stored, Review.fromJson(reviewJson(id: 7, userId: 1, name: 'Ana'))];
      final vm = MovieReviewsViewModel(service, await signedIn(), 2);
      await settle();
      await vm.load();

      expect(vm.myReview?.id, 7);
      expect(vm.showForm, isFalse);
    });

    test('422 from the API maps to field errors', () async {
      final vm = MovieReviewsViewModel(service, await signedIn(), 2);
      await settle();
      await vm.load();
      service.failWith = const ApiException(
        'Los datos enviados no son válidos',
        statusCode: 422,
        errors: [FieldError(message: 'The rating field must be between 1 and 5', field: 'rating')],
      );

      expect(await vm.submit(rating: 4, comment: 'Buena'), isFalse);
      expect(vm.fieldErrors['rating'], 'Elige de 1 a 5 estrellas.');
    });

    test('empty movie ends in the empty state', () async {
      service.stored = [];
      final vm = MovieReviewsViewModel(service, await signedIn(), 2);
      await settle();
      await vm.load();

      expect(vm.status, ViewStatus.empty);
      expect(vm.showForm, isTrue);
    });
  });

  group('ReviewsFeedViewModel', () {
    test('loads reviews and movie options, filters and paginates', () async {
      final service = FakeReviewService()
        ..stored = [
          for (var i = 1; i <= 5; i++) Review.fromJson(reviewJson(id: i, movieId: i.isEven ? 2 : 3)),
        ];
      final vm = ReviewsFeedViewModel(service, FakeMovieService(), pageSize: 2);
      await vm.init();

      expect(vm.status, ViewStatus.ready);
      expect(vm.reviews, hasLength(2));
      expect(vm.hasMore, isTrue);
      expect(vm.movieOptions.map((m) => m.title), ['Coco']);

      await vm.loadMore();
      expect(vm.reviews, hasLength(4));

      vm.setMovie(2);
      await settle();
      expect(vm.reviews.map((r) => r.movie.id).toSet(), {2});
      expect(vm.total, 2);
    });

    test('remove takes the review out of the feed', () async {
      final service = FakeReviewService();
      final vm = ReviewsFeedViewModel(service, FakeMovieService());
      await vm.init();

      expect(await vm.remove(vm.reviews.first), isNull);
      expect(vm.status, ViewStatus.empty);
    });

    test('error state when the API fails', () async {
      final vm = ReviewsFeedViewModel(
        FakeReviewService()..failWith = const ApiException('Sin conexión'),
        FakeMovieService(),
      );
      await vm.load();

      expect(vm.status, ViewStatus.error);
      expect(vm.errorMessage, 'Sin conexión');
    });
  });
}
