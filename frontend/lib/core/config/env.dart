import 'package:flutter/foundation.dart';

/// Base URL of the Mira+ API.
///
/// Override per environment:
///   flutter run --dart-define=API_URL=http://192.168.1.50:3333/api/v1
abstract final class Env {
  static const _apiUrlOverride = String.fromEnvironment('API_URL');

  static String get apiUrl {
    if (_apiUrlOverride.isNotEmpty) return _apiUrlOverride;
    // The Android emulator reaches the host machine through 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3333/api/v1';
    }
    return 'http://localhost:3333/api/v1';
  }
}
