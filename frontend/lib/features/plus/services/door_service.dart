import '../../../core/api/api_client.dart';
import '../../../core/api/paged_result.dart';
import '../../../core/utils/date_format.dart';
import '../models/door_check.dart';

/// PLUS · control de acceso (admins): validate tickets at the door and read the log.
/// A ticket is given as the QR the camera read ([token]) or the code typed by hand ([code]).
class DoorService {
  DoorService(this._api);

  final ApiClient _api;

  static Map<String, String> _input({String? token, String? code}) =>
      token != null ? {'token': token} : {'code': code!.trim().toUpperCase()};

  /// Preview: what would happen, without recording anything.
  /// Throws 422 for a forged QR and 404 for an unknown code.
  Future<DoorCheck> verify({String? token, String? code}) async {
    final json = await _api.post(
      '/admin/tickets/verify',
      body: _input(token: token, code: code),
    ) as Map<String, dynamic>;
    return DoorCheck.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Records the entry: 409 if it already entered, 422 if it cannot enter now.
  Future<DoorCheck> checkIn({String? token, String? code}) async {
    final json = await _api.post(
      '/admin/tickets/check-in',
      body: _input(token: token, code: code),
    ) as Map<String, dynamic>;
    return DoorCheck.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Showtimes of a local day that have bookings, with how many already entered.
  Future<List<ShowtimeAttendance>> fetchAttendance(DateTime day) async {
    final json = await _api.get(
      '/admin/tickets/attendance',
      query: {'date': DateFormatEs.isoDay(day)},
    ) as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(ShowtimeAttendance.fromJson)
        .toList();
  }

  Future<PagedResult<TicketScanEntry>> fetchScans({
    DateTime? day,
    ScanResult? result,
    int? showtimeId,
    int page = 1,
  }) async {
    final json = await _api.get(
      '/admin/ticket-scans',
      query: {
        'date': day == null ? null : DateFormatEs.isoDay(day),
        'result': result?.apiValue,
        'showtimeId': showtimeId,
        'page': page,
      },
    ) as Map<String, dynamic>;
    return PagedResult.fromJson(json, TicketScanEntry.fromJson);
  }
}
