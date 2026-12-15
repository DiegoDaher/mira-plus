import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/paged_result.dart';
import '../../../core/utils/view_status.dart';
import '../models/admin_models.dart';
import '../services/admin_people_service.dart';

/// What a list asks the API for: page, search text and its filters (e.g. cinemaId, date).
class AdminListQuery {
  const AdminListQuery({this.page = 1, this.text, this.filters = const {}});

  final int page;
  final String? text;
  final Map<String, String> filters;

  String? operator [](String key) => filters[key];
}

/// Base of every disposable admin ViewModel: never notifies after dispose.
abstract class _AdminNotifier extends ChangeNotifier {
  bool _disposed = false;

  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Requirement 17: any paginated admin list (movies, showtimes, users, reservations…)
/// with a search box, filters, "load more" and row actions (delete, cancel, role).
class AdminListViewModel<T> extends _AdminNotifier {
  AdminListViewModel(this._fetch, {Map<String, String>? filters}) : filters = {...?filters};

  final Future<PagedResult<T>> Function(AdminListQuery query) _fetch;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  List<T> items = const [];
  int total = 0;
  String text = '';
  final Map<String, String> filters;
  bool loadingMore = false;
  int _page = 1;
  bool _hasMore = false;

  /// Ids of the rows with an action in flight (their buttons show a spinner).
  final Set<Object> busy = {};

  bool get hasMore => _hasMore;

  Future<void> load() async {
    status = ViewStatus.loading;
    notify();
    try {
      final result = await _fetch(AdminListQuery(text: _clean(text), filters: Map.of(filters)));
      _apply(result, append: false);
      errorMessage = null;
      status = items.isEmpty ? ViewStatus.empty : ViewStatus.ready;
    } on ApiException catch (e) {
      errorMessage = e.message;
      status = ViewStatus.error;
    }
    notify();
  }

  Future<void> loadMore() async {
    if (!_hasMore || loadingMore) return;
    loadingMore = true;
    notify();
    try {
      final result = await _fetch(
        AdminListQuery(page: _page + 1, text: _clean(text), filters: Map.of(filters)),
      );
      _apply(result, append: true);
    } on ApiException catch (e) {
      errorMessage = e.message;
    }
    loadingMore = false;
    notify();
  }

  Future<void> search(String value) async {
    if (value.trim() == text.trim()) return;
    text = value;
    await load();
  }

  /// Sets (or with null removes) one filter and reloads from the first page.
  Future<void> setFilter(String key, String? value) async {
    if (filters[key] == value) return;
    if (value == null) {
      filters.remove(key);
    } else {
      filters[key] = value;
    }
    await load();
  }

  /// Runs a row action. Returns null when it worked, or the API's message
  /// (409 "tiene reservas…", 422…) to show in a snackbar. Reloads on success.
  Future<String?> runAction(Object id, Future<void> Function() action) async {
    busy.add(id);
    notify();
    try {
      await action();
      busy.remove(id);
      await load();
      return null;
    } on ApiException catch (e) {
      busy.remove(id);
      notify();
      return e.message;
    }
  }

  void _apply(PagedResult<T> result, {required bool append}) {
    items = append ? [...items, ...result.items] : result.items;
    total = result.total;
    _page = result.currentPage;
    _hasMore = result.hasMore;
  }

  static String? _clean(String value) => value.trim().isEmpty ? null : value.trim();
}

/// Requirement 17: the create/edit pages. Loads what the form needs ([T]: the record
/// and its selectors), saves and deletes. A 422 fills [fieldErrors] (one per field) and
/// shakes the card; any other error shows [errorMessage] (e.g. 409 with the reason).
class AdminEditorViewModel<T> extends _AdminNotifier {
  AdminEditorViewModel(this._load);

  final Future<T> Function() _load;

  ViewStatus status = ViewStatus.initial;
  T? data;
  String? errorMessage;
  Map<String, String> fieldErrors = const {};
  bool saving = false;
  bool deleting = false;

  /// Increments on every failed save: the form card shakes.
  int shakes = 0;

  Future<void> load() async {
    status = ViewStatus.loading;
    notify();
    try {
      data = await _load();
      errorMessage = null;
      status = ViewStatus.ready;
    } on ApiException catch (e) {
      errorMessage = e.message;
      status = ViewStatus.error;
    }
    notify();
  }

  /// Returns what [action] returned, or null when it failed.
  Future<R?> save<R>(Future<R> Function() action) async {
    saving = true;
    errorMessage = null;
    fieldErrors = const {};
    notify();
    try {
      final result = await action();
      saving = false;
      notify();
      return result;
    } on ApiException catch (e) {
      saving = false;
      shakes++;
      if (e.isValidation && e.errors.any((err) => err.field != null)) {
        fieldErrors = {
          for (final err in e.errors.reversed)
            if (err.field != null) err.field!.split('.').first: err.message,
        };
        errorMessage = 'Revisa los campos marcados.';
      } else {
        errorMessage = e.message;
      }
      notify();
      return null;
    }
  }

  /// True when deleted; otherwise [errorMessage] says why (409 with active reservations…).
  Future<bool> delete(Future<void> Function() action) async {
    deleting = true;
    errorMessage = null;
    notify();
    try {
      await action();
      deleting = false;
      notify();
      return true;
    } on ApiException catch (e) {
      deleting = false;
      shakes++;
      errorMessage = e.message;
      notify();
      return false;
    }
  }

  /// Lets the screen clear a field error as soon as the user edits it.
  void clearFieldError(String field) {
    if (!fieldErrors.containsKey(field)) return;
    fieldErrors = Map.of(fieldErrors)..remove(field);
    notify();
  }
}

/// "Resumen": the overview numbers of GET /admin/stats.
class AdminOverviewViewModel extends _AdminNotifier {
  AdminOverviewViewModel(this._service);

  final AdminPeopleService _service;

  ViewStatus status = ViewStatus.initial;
  String? errorMessage;
  AdminStats? stats;

  Future<void> load() async {
    status = ViewStatus.loading;
    notify();
    try {
      stats = await _service.fetchStats();
      errorMessage = null;
      status = ViewStatus.ready;
    } on ApiException catch (e) {
      errorMessage = e.message;
      status = ViewStatus.error;
    }
    notify();
  }
}
