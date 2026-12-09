import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/showtime.dart';
import '../services/showtime_service.dart';

/// Showtimes of one movie (grouped by cinema) or one cinema (grouped by movie)
/// for the selected day of the coming week.
class ShowtimesViewModel extends ChangeNotifier {
  ShowtimesViewModel(this._service, {this.movieId, this.cinemaId, DateTime Function()? clock})
    : assert(movieId != null || cinemaId != null),
      _clock = clock ?? DateTime.now {
    selectedDate = days.first;
  }

  /// How many days the date strip offers (the API accepts up to 14).
  static const dayCount = 7;

  final ShowtimeService _service;
  final int? movieId;
  final int? cinemaId;
  final DateTime Function() _clock;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Showtime> showtimes = const [];
  late DateTime selectedDate;

  int _requestId = 0;
  bool _disposed = false;

  /// Today and the following days, at local midnight.
  List<DateTime> get days {
    final now = _clock();
    return [for (var i = 0; i < dayCount; i++) DateTime(now.year, now.month, now.day + i)];
  }

  bool get isLastDay => selectedDate == days.last;

  /// Showtimes grouped by cinema (movie mode) or by movie (cinema mode),
  /// keeping the API's chronological order inside each group.
  List<ShowtimeGroup> get groups {
    final map = <int, ShowtimeGroup>{};
    for (final s in showtimes) {
      final key = movieId != null ? s.cinema.id : s.movie.id;
      map.putIfAbsent(key, () => ShowtimeGroup(s)).showtimes.add(s);
    }
    return map.values.toList();
  }

  Future<void> load() async {
    final requestId = ++_requestId;
    _set(ViewStatus.loading);
    try {
      final result = await _service.fetchShowtimes(
        movieId: movieId,
        cinemaId: cinemaId,
        date: selectedDate,
      );
      if (requestId != _requestId) return; // the user picked another day meanwhile
      showtimes = result;
      errorMessage = null;
      _set(result.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  Future<void> selectDate(DateTime date) {
    selectedDate = date;
    return load();
  }

  Future<void> nextDay() {
    final all = days;
    final index = all.indexOf(selectedDate);
    return selectDate(all[(index + 1).clamp(0, all.length - 1)]);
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

/// Showtimes sharing a cinema or a movie; [first] carries the shared data.
class ShowtimeGroup {
  ShowtimeGroup(this.first);

  final Showtime first;
  final List<Showtime> showtimes = [];
}
