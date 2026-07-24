import '../models/device_model.dart';
import '../services/scanner_service.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';

/// Coordinates live network discovery with locally persisted device data
/// (nicknames, favorites, known history). This is the single source of
/// truth the UI layer talks to — it never returns placeholder devices.
class DeviceRepository {
  final ScannerService _scanner;
  final StorageService _storage;
  final NotificationService _notifications;

  DeviceRepository(this._scanner, this._storage, this._notifications);

  List<DeviceModel> getKnownDevices() => _storage.getAllDevices();

  Future<List<DeviceModel>> scanAndMerge({
    required String subnetBase,
    required bool notifyOnNew,
    void Function(int scanned, int total)? onProgress,
  }) async {
    final discovered = await _scanner.scanSubnet(
      subnetBase: subnetBase,
      onProgress: onProgress,
    );

    final mdnsHostnames = await _scanner.discoverViaMdns();

    final merged = <DeviceModel>[];
    for (final found in discovered) {
      final existing = _storage.getDevice(found.ipAddress);
      final hostname = found.hostname ?? mdnsHostnames[found.ipAddress];
      final isNew = existing == null;

      final device = existing ??
          DeviceModel(ipAddress: found.ipAddress, hostname: hostname);

      device
        ..hostname = hostname ?? device.hostname
        ..macAddress = found.macAddress ?? device.macAddress
        ..manufacturer = found.manufacturer ?? device.manufacturer
        ..isOnline = true
        ..lastSeen = DateTime.now();

      await _storage.saveDevice(device);
      merged.add(device);

      if (isNew && notifyOnNew) {
        await _notifications.notifyNewDevice(device.displayName, device.ipAddress);
      }
    }

    // Mark previously-known devices that didn't respond this scan as offline
    // rather than deleting their history.
    final discoveredIps = discovered.map((d) => d.ipAddress).toSet();
    for (final known in _storage.getAllDevices()) {
      if (!discoveredIps.contains(known.ipAddress)) {
        known.isOnline = false;
        await _storage.saveDevice(known);
      }
    }

    merged.sort((a, b) {
      final aLast = int.tryParse(a.ipAddress.split('.').last) ?? 0;
      final bLast = int.tryParse(b.ipAddress.split('.').last) ?? 0;
      return aLast.compareTo(bLast);
    });
    return getKnownDevices()
      ..sort((a, b) => a.ipAddress.compareTo(b.ipAddress));
  }

  Future<void> renameDevice(DeviceModel device, String newName) async {
    device.customName = newName;
    await _storage.saveDevice(device);
  }

  Future<void> toggleFavorite(DeviceModel device) async {
    device.isFavorite = !device.isFavorite;
    await _storage.saveDevice(device);
  }
}
