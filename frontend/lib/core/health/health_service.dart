import '../api/api_client.dart';

class HealthStatus {
  const HealthStatus({required this.ok, required this.dbUp});

  final bool ok;
  final bool dbUp;

  factory HealthStatus.fromJson(Map<String, dynamic> json) =>
      HealthStatus(ok: json['status'] == 'ok', dbUp: json['db'] == 'up');
}

/// Calls GET /health — proves Flutter ↔ AdonisJS ↔ MySQL are connected.
class HealthService {
  HealthService(this._api);

  final ApiClient _api;

  Future<HealthStatus> check() async {
    final json = await _api.get('/health') as Map<String, dynamic>;
    return HealthStatus.fromJson(json);
  }
}
