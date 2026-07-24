import 'package:permission_handler/permission_handler.dart';

/// Wraps [permission_handler] so the rest of the app never has to think
/// about platform-specific permission quirks (e.g. Android requires
/// location permission to read Wi-Fi SSID/BSSID on API 29+).
class PermissionService {
  /// Location permission is required by Android to expose SSID/BSSID and
  /// nearby Wi-Fi scan results. Without it we still run — SSID just shows
  /// as "Unknown" and scanning falls back to subnet-only discovery.
  Future<bool> requestLocationPermission() async {
    final status = await Permission.locationWhenInUse.status;
    if (status.isGranted) return true;

    final result = await Permission.locationWhenInUse.request();
    return result.isGranted;
  }

  Future<bool> requestNotificationPermission() async {
    final status = await Permission.notification.status;
    if (status.isGranted) return true;
    final result = await Permission.notification.request();
    return result.isGranted;
  }

  Future<bool> get isLocationGranted async =>
      (await Permission.locationWhenInUse.status).isGranted;

  Future<bool> get isLocationPermanentlyDenied async =>
      (await Permission.locationWhenInUse.status).isPermanentlyDenied;

  Future<void> openSettings() => openAppSettings();
}
