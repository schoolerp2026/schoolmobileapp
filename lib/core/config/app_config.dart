import 'package:flutter/foundation.dart';

/// Build-time settings. Change the API address without editing code:
///
///     flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5002/api/v1
abstract final class AppConfig {
  static const appName = 'Educript School';

  /// The Educript backend (`schoolerpbackend`, `PORT` in its `.env`, route prefix `/api/v1`).
  static String get apiBaseUrl {
    const fromBuild = String.fromEnvironment('API_BASE_URL');
    if (fromBuild.isNotEmpty) return fromBuild;
    // The Android emulator reaches the computer's localhost through 10.0.2.2.
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return isAndroid
        ? 'http://10.0.2.2:5002/api/v1'
        : 'http://localhost:5002/api/v1';
  }
}
