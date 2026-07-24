import 'package:hive_flutter/hive_flutter.dart';
import '../core/constants.dart';
import '../models/device_model.dart';

/// Thin wrapper around Hive. Kept separate from repositories so the
/// storage engine could be swapped (e.g. for Isar) without touching
/// business logic elsewhere.
class StorageService {
  late Box<DeviceModel> _devicesBox;
  late Box _settingsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(DeviceModelAdapter());
    }
    _devicesBox = await Hive.openBox<DeviceModel>(AppConstants.devicesBox);
    _settingsBox = await Hive.openBox(AppConstants.settingsBox);
  }

  // ---- Devices ----
  Box<DeviceModel> get devicesBox => _devicesBox;

  DeviceModel? getDevice(String ip) => _devicesBox.get(ip);

  Future<void> saveDevice(DeviceModel device) =>
      _devicesBox.put(device.ipAddress, device);

  List<DeviceModel> getAllDevices() => _devicesBox.values.toList();

  // ---- Settings ----
  bool get darkMode => _settingsBox.get(AppConstants.keyDarkMode, defaultValue: false);
  Future<void> setDarkMode(bool value) =>
      _settingsBox.put(AppConstants.keyDarkMode, value);

  bool get notificationsEnabled =>
      _settingsBox.get(AppConstants.keyNotifications, defaultValue: true);
  Future<void> setNotificationsEnabled(bool value) =>
      _settingsBox.put(AppConstants.keyNotifications, value);

  bool get autoScanEnabled =>
      _settingsBox.get(AppConstants.keyAutoScan, defaultValue: false);
  Future<void> setAutoScanEnabled(bool value) =>
      _settingsBox.put(AppConstants.keyAutoScan, value);
}
