import 'package:flutter/foundation.dart';

/// Available application environments.
enum AppEnvironment {
  development,
  production;

  static AppEnvironment fromName(String? value) {
    return switch (value?.trim().toLowerCase()) {
      'prod' || 'production' => AppEnvironment.production,
      _ => AppEnvironment.development,
    };
  }

  String get label => switch (this) {
    AppEnvironment.development => 'Development',
    AppEnvironment.production => 'Production',
  };

  /// Default API base URL for each environment.
  ///
  /// The development URL targets the Android emulator loopback
  /// (`10.0.2.2`). The production URL is a placeholder and must be
  /// replaced with the real HTTPS endpoint when it becomes available.
  String get defaultApiBaseUrl => switch (this) {
    AppEnvironment.development => 'http://10.0.2.2:8000/api/v1',
    AppEnvironment.production => 'https://api.crewsync.app/api/v1',
  };
}

/// Centralized environment configuration.
///
/// Values are injected at build time:
/// `flutter run --dart-define=APP_ENV=development`
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1`
abstract final class Env {
  static const String _environmentName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String _apiBaseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
  );

  static const bool _fixturesRequested = bool.fromEnvironment(
    'USE_DEV_FIXTURES',
    defaultValue: false,
  );

  static AppEnvironment get environment =>
      AppEnvironment.fromName(_environmentName);

  /// Base URL used by Dio. A build-time override always wins.
  static String get apiBaseUrl => _apiBaseUrlOverride.isNotEmpty
      ? _apiBaseUrlOverride
      : environment.defaultApiBaseUrl;

  /// Development fixtures are never available in release builds or in
  /// production, even when the flag is accidentally enabled.
  static bool get useDevFixtures =>
      _fixturesRequested &&
      !kReleaseMode &&
      environment == AppEnvironment.development;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
