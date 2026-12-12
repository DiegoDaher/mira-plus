import 'package:flutter/foundation.dart';

import '../../../core/api/api_exception.dart';
import '../models/door_check.dart';
import '../services/door_service.dart';

/// Where the door stands with the current ticket.
enum DoorState {
  /// Waiting for a QR or a code.
  idle,

  /// Asking the API.
  checking,

  /// A valid ticket waiting for «Registrar entrada».
  ready,

  /// The entry was recorded.
  entered,

  /// The API turned the ticket away (already used, cancelled, forged…).
  rejected,
}

/// PLUS · «Validar entrada» (admins). A scan first asks for a preview (nothing is
/// recorded) and the admin confirms the entry; with [autoCheckIn] the scan records it
/// directly, for a busy door. The same QR read twice in a row within [_repeatWindow]
/// is ignored: the camera reports it many times per second.
class DoorCheckViewModel extends ChangeNotifier {
  DoorCheckViewModel(this._service, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DoorService _service;
  final DateTime Function() _clock;
  static const _repeatWindow = Duration(seconds: 4);

  DoorState state = DoorState.idle;
  DoorCheck? check;
  DoorRejection? rejection;
  bool autoCheckIn = false;

  /// Entries recorded from this screen (a counter for the door).
  int enteredCount = 0;

  String? _token;
  String? _code;
  String? _lastScan;
  DateTime? _lastScanAt;
  bool _disposed = false;

  bool get busy => state == DoorState.checking;

  void setAutoCheckIn(bool value) {
    autoCheckIn = value;
    _notify();
  }

  /// What the camera read.
  Future<void> onScanned(String token) async {
    final value = token.trim();
    if (value.isEmpty || busy) return;
    final now = _clock();
    if (value == _lastScan && now.difference(_lastScanAt!) < _repeatWindow) return;
    _lastScan = value;
    _lastScanAt = now;
    _token = value;
    _code = null;
    await (autoCheckIn ? confirm() : _preview());
  }

  /// A code typed by hand (when the QR cannot be read).
  Future<void> submitCode(String code) async {
    if (busy || code.trim().isEmpty) return;
    _token = null;
    _code = code;
    await _preview();
  }

  Future<void> _preview() => _run(() => _service.verify(token: _token, code: _code), record: false);

  /// «Registrar entrada».
  Future<void> confirm() => _run(() => _service.checkIn(token: _token, code: _code), record: true);

  /// Back to waiting for the next ticket.
  void reset() {
    state = DoorState.idle;
    check = null;
    rejection = null;
    _token = null;
    _code = null;
    _notify();
  }

  Future<void> _run(Future<DoorCheck> Function() request, {required bool record}) async {
    state = DoorState.checking;
    rejection = null;
    _notify();
    try {
      final result = await request();
      check = result;
      if (!result.canEnter) {
        rejection = DoorRejection(
          result: result.result,
          message: result.message,
          checkedInAt: result.checkedInAt,
        );
        state = DoorState.rejected;
      } else if (record) {
        enteredCount++;
        state = DoorState.entered;
      } else {
        state = DoorState.ready;
      }
    } on ApiException catch (e) {
      if (e.isNetworkError || e.isUnauthorized || e.isForbidden) {
        rejection = DoorRejection(result: ScanResult.invalid, message: e.message);
      } else {
        rejection = DoorRejection.fromApi(e);
      }
      state = DoorState.rejected;
    }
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

/// PLUS · «Accesos» of the admin panel: attendance of a day and its access log.
class AccessLogViewModel extends ChangeNotifier {
  AccessLogViewModel(this._service, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    day = _today();
  }

  final DoorService _service;
  final DateTime Function() _clock;

  late DateTime day;
  ScanResult? result;

  bool loading = false;
  String? errorMessage;
  List<ShowtimeAttendance> attendance = const [];
  List<TicketScanEntry> scans = const [];
  int totalScans = 0;
  bool loadingMore = false;
  int _page = 1;
  bool _hasMore = false;
  int _requestId = 0;
  bool _disposed = false;

  bool get hasMore => _hasMore;
  bool get isToday => day == _today();

  DateTime _today() {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> load() async {
    final requestId = ++_requestId;
    loading = true;
    _notify();
    try {
      final rows = await _service.fetchAttendance(day);
      final page = await _service.fetchScans(day: day, result: result);
      if (requestId != _requestId) return;
      attendance = rows;
      scans = page.items;
      totalScans = page.total;
      _page = page.currentPage;
      _hasMore = page.hasMore;
      errorMessage = null;
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
    }
    loading = false;
    _notify();
  }

  Future<void> loadMore() async {
    if (!_hasMore || loadingMore) return;
    loadingMore = true;
    _notify();
    try {
      final page = await _service.fetchScans(day: day, result: result, page: _page + 1);
      scans = [...scans, ...page.items];
      _page = page.currentPage;
      _hasMore = page.hasMore;
    } on ApiException catch (e) {
      errorMessage = e.message;
    }
    loadingMore = false;
    _notify();
  }

  /// Days back from today (0 = today, 1 = yesterday).
  Future<void> setDaysAgo(int days) {
    day = _today().subtract(Duration(days: days));
    return load();
  }

  Future<void> setResult(ScanResult? value) {
    result = value;
    return load();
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
