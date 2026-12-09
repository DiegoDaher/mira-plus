import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/view_status.dart';
import '../models/cinema.dart';
import '../services/cinema_service.dart';

/// "Cines": every cinema, with a city filter applied on the loaded list.
class CinemasViewModel extends ChangeNotifier {
  CinemasViewModel(this._service);

  final CinemaService _service;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<Cinema> _all = const [];
  String? city;

  bool _disposed = false;

  /// Cities present in the data, alphabetically.
  List<String> get cities => (_all.map((c) => c.city).whereType<String>().toSet().toList()..sort());

  List<Cinema> get cinemas => city == null ? _all : _all.where((c) => c.city == city).toList();

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      _all = await _service.fetchCinemas();
      errorMessage = null;
      _set(_all.isEmpty ? ViewStatus.empty : ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.message;
      _set(ViewStatus.error);
    }
  }

  void setCity(String? value) {
    city = value;
    if (!_disposed) notifyListeners();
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

/// A cinema with its rooms and their capacity.
class CinemaDetailViewModel extends ChangeNotifier {
  CinemaDetailViewModel(this._service, this.cinemaId);

  final CinemaService _service;
  final int cinemaId;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  Cinema? cinema;
  bool _disposed = false;

  Future<void> load() async {
    _set(ViewStatus.loading);
    try {
      cinema = await _service.fetchCinema(cinemaId);
      errorMessage = null;
      _set(ViewStatus.ready);
    } on ApiException catch (e) {
      errorMessage = e.isNotFound ? 'Este cine no existe o ya no está disponible.' : e.message;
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
