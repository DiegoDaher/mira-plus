import 'package:flutter_test/flutter_test.dart';
import 'package:mira_plus/core/api/paged_result.dart';
import 'package:mira_plus/features/movies/models/movie.dart';

const movieJson = {
  'id': 2,
  'title': 'Coco',
  'slug': 'coco',
  'synopsis': 'Miguel sueña con ser músico.',
  'year': 2017,
  'durationMin': 105,
  'classification': 'A',
  'rating': 8.4,
  'posterUrl': 'https://example.test/coco.jpg',
  'backdropUrl': null,
  'releaseDate': '2017-10-27',
  'isUpcoming': false,
  'genres': [
    {'id': 2, 'name': 'Animación', 'slug': 'animacion'},
  ],
};

void main() {
  test('Movie.fromJson parses the API payload', () {
    final movie = Movie.fromJson(movieJson);

    expect(movie.title, 'Coco');
    expect(movie.rating, 8.4);
    expect(movie.releaseDate, DateTime(2017, 10, 27));
    expect(movie.genres.single.slug, 'animacion');
    expect(movie.primaryGenre, 'Animación');
    expect(movie.heroImageUrl, movie.posterUrl);
    expect(movie.durationLabel, '1h 45m');
  });

  test('Movie reads trailerUrl and knows if it is unreleased', () {
    final movie = Movie.fromJson({
      ...movieJson,
      'trailerUrl': 'https://www.youtube.com/watch?v=abc',
      'releaseDate': '2030-01-15',
      'isUpcoming': true,
    });
    expect(movie.trailerUrl, 'https://www.youtube.com/watch?v=abc');
    expect(movie.isUnreleased(DateTime(2029, 12, 31)), isTrue);
    expect(movie.isUnreleased(DateTime(2030, 1, 16)), isFalse);
    expect(Movie.fromJson(movieJson).trailerUrl, isNull);
  });

  test('Movie.toJson round-trips', () {
    final again = Movie.fromJson(Movie.fromJson(movieJson).toJson());
    expect(again.toJson(), Movie.fromJson(movieJson).toJson());
  });

  test('PagedResult reads Lucid paginator meta', () {
    final page = PagedResult.fromJson({
      'meta': {'total': 8, 'currentPage': 1, 'lastPage': 1},
      'data': [movieJson],
    }, Movie.fromJson);

    expect(page.total, 8);
    expect(page.items.single.id, 2);
    expect(page.hasMore, isFalse);
  });
}
