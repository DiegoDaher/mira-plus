import 'package:flutter/foundation.dart';

import '../api/api_exception.dart';
import 'health_service.dart';

enum ApiConnection { checking, online, offline }

class HealthViewModel extends ChangeNotifier {
  HealthViewModel(this._service);

  final HealthService _service;

  ApiConnection connection = ApiConnection.checking;
  String? errorMessage;

  Future<void> check() async {
    connection = ApiConnection.checking;
    notifyListeners();
    try {
      final status = await _service.check();
      connection = status.ok && status.dbUp ? ApiConnection.online : ApiConnection.offline;
      errorMessage = status.dbUp ? null : 'La API respondió, pero la base de datos no.';
    } on ApiException catch (e) {
      connection = ApiConnection.offline;
      errorMessage = e.message;
    }
    notifyListeners();
  }
}
