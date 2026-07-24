import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/permissions/permission_service.dart';
import '../models/device_model.dart';
import '../models/network_info_model.dart';
import '../repositories/device_repository.dart';
import '../repositories/network_repository.dart';
import '../services/network_service.dart';
import '../services/notification_service.dart';
import '../services/oui_lookup_service.dart';
import '../services/scanner_service.dart';
import '../services/speed_test_service.dart';
import '../services/storage_service.dart';

// ---- Singletons (created once in main() and overridden into the tree) ----
final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('Overridden in main()');
});
final notificationServiceProvider = Provider<NotificationService>((ref) {
  throw UnimplementedError('Overridden in main()');
});

// ---- Stateless services ----
final permissionServiceProvider = Provider((ref) => PermissionService());
final networkServiceProvider = Provider((ref) => NetworkService());
final speedTestServiceProvider = Provider((ref) => SpeedTestService());
final ouiLookupServiceProvider = Provider((ref) {
  final service = OuiLookupService();
  service.load(); // fire-and-forget; lookups no-op until loaded
  return service;
});
final scannerServiceProvider = Provider(
  (ref) => ScannerService(ref.watch(ouiLookupServiceProvider)),
);

// ---- Repositories ----
final networkRepositoryProvider = Provider(
  (ref) => NetworkRepository(ref.watch(networkServiceProvider)),
);
final deviceRepositoryProvider = Provider(
  (ref) => DeviceRepository(
    ref.watch(scannerServiceProvider),
    ref.watch(storageServiceProvider),
    ref.watch(notificationServiceProvider),
  ),
);

// ---- App state ----
final darkModeProvider = StateProvider<bool>(
  (ref) => ref.watch(storageServiceProvider).darkMode,
);

final notificationsEnabledProvider = StateProvider<bool>(
  (ref) => ref.watch(storageServiceProvider).notificationsEnabled,
);

final autoScanEnabledProvider = StateProvider<bool>(
  (ref) => ref.watch(storageServiceProvider).autoScanEnabled,
);

/// Current live network info. Call `ref.refresh(networkInfoProvider)` after
/// permission grants or connectivity changes to re-read it.
final networkInfoProvider = FutureProvider<NetworkInfoModel>((ref) async {
  return ref.watch(networkRepositoryProvider).getNetworkInfo();
});

/// Notifier driving a subnet scan and holding the current device list plus
/// progress state for the UI.
class DeviceScanState {
  final List<DeviceModel> devices;
  final bool isScanning;
  final int scannedCount;
  final int totalCount;
  final String? error;

  const DeviceScanState({
    this.devices = const [],
    this.isScanning = false,
    this.scannedCount = 0,
    this.totalCount = 254,
    this.error,
  });

  DeviceScanState copyWith({
    List<DeviceModel>? devices,
    bool? isScanning,
    int? scannedCount,
    int? totalCount,
    String? error,
  }) {
    return DeviceScanState(
      devices: devices ?? this.devices,
      isScanning: isScanning ?? this.isScanning,
      scannedCount: scannedCount ?? this.scannedCount,
      totalCount: totalCount ?? this.totalCount,
      error: error,
    );
  }
}

class DeviceScanNotifier extends StateNotifier<DeviceScanState> {
  final Ref ref;
  Timer? _autoScanTimer;

  DeviceScanNotifier(this.ref)
      : super(DeviceScanState(
          devices: ref.read(deviceRepositoryProvider).getKnownDevices(),
        )) {
    _syncAutoScan();
    ref.listen(autoScanEnabledProvider, (_, __) => _syncAutoScan());
  }

  /// Auto Scan re-runs a scan every few minutes WHILE THE APP IS OPEN. This
  /// is a real, working feature — but it is foreground-only. True
  /// background scanning (while the app is closed) would need the
  /// `workmanager` plugin plus additional native Android setup (a foreground
  /// service or WorkManager constraints), which is out of scope here; we'd
  /// rather ship a foreground auto-scan that actually works than a
  /// background toggle that silently does nothing. This is documented in
  /// the README and in the Settings screen subtitle.
  void _syncAutoScan() {
    _autoScanTimer?.cancel();
    final enabled = ref.read(autoScanEnabledProvider);
    if (enabled) {
      _autoScanTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => scan(),
      );
    }
  }

  @override
  void dispose() {
    _autoScanTimer?.cancel();
    super.dispose();
  }

  Future<void> scan() async {
    final networkInfo = await ref.read(networkInfoProvider.future);
    final subnetBase = ref
        .read(networkServiceProvider)
        .subnetBaseFromLocalIp(networkInfo.localIp);

    if (subnetBase == null) {
      state = state.copyWith(
        error: 'Connect to Wi-Fi to scan your network.',
        isScanning: false,
      );
      return;
    }

    state = state.copyWith(isScanning: true, scannedCount: 0, error: null);
    try {
      final notifyOnNew = ref.read(notificationsEnabledProvider);
      final devices = await ref.read(deviceRepositoryProvider).scanAndMerge(
            subnetBase: subnetBase,
            notifyOnNew: notifyOnNew,
            onProgress: (scanned, total) {
              state = state.copyWith(scannedCount: scanned, totalCount: total);
            },
          );
      state = state.copyWith(devices: devices, isScanning: false);
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        error: 'Scan failed: ${e.toString()}',
      );
    }
  }

  Future<void> rename(DeviceModel device, String name) async {
    await ref.read(deviceRepositoryProvider).renameDevice(device, name);
    state = state.copyWith(devices: ref.read(deviceRepositoryProvider).getKnownDevices());
  }

  Future<void> toggleFavorite(DeviceModel device) async {
    await ref.read(deviceRepositoryProvider).toggleFavorite(device);
    state = state.copyWith(devices: ref.read(deviceRepositoryProvider).getKnownDevices());
  }
}

final deviceScanProvider =
    StateNotifierProvider<DeviceScanNotifier, DeviceScanState>(
  (ref) => DeviceScanNotifier(ref),
);

/// Speed test run state.
class SpeedTestState {
  final bool isRunning;
  final String phase; // 'idle' | 'ping' | 'download' | 'upload' | 'done'
  final double phaseProgress;
  final double? downloadMbps;
  final double? uploadMbps;
  final int? pingMs;
  final String? error;

  const SpeedTestState({
    this.isRunning = false,
    this.phase = 'idle',
    this.phaseProgress = 0,
    this.downloadMbps,
    this.uploadMbps,
    this.pingMs,
    this.error,
  });

  SpeedTestState copyWith({
    bool? isRunning,
    String? phase,
    double? phaseProgress,
    double? downloadMbps,
    double? uploadMbps,
    int? pingMs,
    String? error,
  }) {
    return SpeedTestState(
      isRunning: isRunning ?? this.isRunning,
      phase: phase ?? this.phase,
      phaseProgress: phaseProgress ?? this.phaseProgress,
      downloadMbps: downloadMbps ?? this.downloadMbps,
      uploadMbps: uploadMbps ?? this.uploadMbps,
      pingMs: pingMs ?? this.pingMs,
      error: error,
    );
  }
}

class SpeedTestNotifier extends StateNotifier<SpeedTestState> {
  final Ref ref;
  SpeedTestNotifier(this.ref) : super(const SpeedTestState());

  Future<void> run() async {
    state = const SpeedTestState(isRunning: true, phase: 'ping');
    try {
      final service = ref.read(speedTestServiceProvider);
      final result = await service.runFullTest(
        onProgress: (phase, progress) {
          state = state.copyWith(phase: phase, phaseProgress: progress);
        },
      );
      state = state.copyWith(
        isRunning: false,
        phase: 'done',
        downloadMbps: result.downloadMbps,
        uploadMbps: result.uploadMbps,
        pingMs: result.pingMs,
      );
    } catch (e) {
      state = state.copyWith(
        isRunning: false,
        phase: 'idle',
        error: 'Speed test failed: check your connection and try again.',
      );
    }
  }
}

final speedTestProvider =
    StateNotifierProvider<SpeedTestNotifier, SpeedTestState>(
  (ref) => SpeedTestNotifier(ref),
);
