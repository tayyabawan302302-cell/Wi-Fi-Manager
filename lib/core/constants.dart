/// Central place for magic numbers/strings used across the app.
/// Keeping these here avoids scattering literals through the codebase.
class AppConstants {
  AppConstants._();

  static const String appName = 'WiFi Manager';

  // Hive box names
  static const String settingsBox = 'settings_box';
  static const String devicesBox = 'devices_box';

  // Hive keys
  static const String keyDarkMode = 'dark_mode';
  static const String keyNotifications = 'notifications_enabled';
  static const String keyAutoScan = 'auto_scan_enabled';

  // Network scan tuning
  static const int scanConcurrency = 24; // hosts probed in parallel
  static const Duration scanPortTimeout = Duration(milliseconds: 400);
  static const List<int> probePorts = [80, 443, 22, 445, 8080, 62078];

  // Speed test
  // Public, unauthenticated test endpoints used only to measure throughput.
  static const String speedTestDownloadUrl =
      'https://speed.hetzner.de/10MB.bin';
  static const String speedTestUploadEchoUrl =
      'https://httpbin.org/post';
  static const int speedTestUploadPayloadBytes = 2 * 1024 * 1024; // 2MB
}
