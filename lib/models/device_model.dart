import 'package:hive/hive.dart';

part 'device_model.g.dart';

/// A device discovered on the local subnet.
///
/// IMPORTANT / HONEST LIMITATION:
/// Since Android 10 (API 29), apps cannot read the ARP table or the real
/// hardware MAC address of other devices on the network without root —
/// this is an intentional Android privacy restriction, not a bug. So:
///   - [ipAddress] is always real (derived from an actual reachable probe).
///   - [hostname] is real when the device advertises one via mDNS/NetBIOS.
///   - [macAddress] and [manufacturer] are populated ONLY when the local
///     ARP cache exposes them (rooted devices, some emulators, or when the
///     OS still allows read access) — otherwise they stay null and the UI
///     shows "Not available on this Android version" instead of a fake
///     vendor name.
@HiveType(typeId: 0)
class DeviceModel extends HiveObject {
  @HiveField(0)
  final String ipAddress;

  @HiveField(1)
  String? hostname;

  @HiveField(2)
  String? macAddress;

  @HiveField(3)
  String? manufacturer;

  @HiveField(4)
  String? customName;

  @HiveField(5)
  bool isFavorite;

  @HiveField(6)
  bool isOnline;

  @HiveField(7)
  DateTime lastSeen;

  @HiveField(8)
  DateTime firstSeen;

  DeviceModel({
    required this.ipAddress,
    this.hostname,
    this.macAddress,
    this.manufacturer,
    this.customName,
    this.isFavorite = false,
    this.isOnline = true,
    DateTime? lastSeen,
    DateTime? firstSeen,
  })  : lastSeen = lastSeen ?? DateTime.now(),
        firstSeen = firstSeen ?? DateTime.now();

  String get displayName =>
      customName?.trim().isNotEmpty == true
          ? customName!.trim()
          : (hostname?.trim().isNotEmpty == true ? hostname! : ipAddress);

  String get deviceTypeGuess {
    // Best-effort guess from hostname patterns only — never fabricated
    // hardware detail. Falls back to "Device" when nothing matches.
    final h = (hostname ?? '').toLowerCase();
    if (h.contains('iphone') || h.contains('android')) return 'Phone';
    if (h.contains('ipad') || h.contains('tablet')) return 'Tablet';
    if (h.contains('tv') || h.contains('roku') || h.contains('chromecast')) {
      return 'TV / Media';
    }
    if (h.contains('macbook') || h.contains('laptop') || h.contains('pc')) {
      return 'Computer';
    }
    if (h.contains('print')) return 'Printer';
    return 'Device';
  }
}
