/// Konfigurasi aplikasi. Jangan hardcode URL di tempat lain.
///
/// Mode demo (default): seluruh request Dio dilayani MockServer in-memory yang
/// meniru kontrak REST API Laravel `/api/v1` (endpoint, envelope, status code).
///
/// Terhubung ke backend Laravel:
///   flutter run --dart-define=USE_MOCK_API=false \
///               --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
class AppConfig {
  static const bool useMockApi =
      bool.fromEnvironment('USE_MOCK_API', defaultValue: true);

  /// Emulator Android: 10.0.2.2 menunjuk ke localhost komputer.
  /// HP fisik: gunakan IP LAN komputer (bukan 127.0.0.1).
  static const String baseUrl = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000/api/v1');

  static const int maxUploadBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedUploadExt = ['jpg', 'jpeg', 'png', 'webp'];
  static const int perPage = 15;
}
