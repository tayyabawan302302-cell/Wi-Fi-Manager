/// Snapshot of the current Wi-Fi connection, sourced entirely from live
/// platform APIs (network_info_plus / connectivity_plus). No field here is
/// ever populated with placeholder data — if a value can't be read, it is
/// null and the UI shows "Unavailable" rather than a fake value.
class NetworkInfoModel {
  final String? ssid;
  final String? bssid;
  final String? routerIp; // gateway IP (network_info_plus wifiGatewayIP)
  final String? localIp; // this device's IP on the LAN
  final String? subnetMask;
  final bool isConnected;
  final int? signalStrengthDbm; // null when platform doesn't expose it

  const NetworkInfoModel({
    this.ssid,
    this.bssid,
    this.routerIp,
    this.localIp,
    this.subnetMask,
    required this.isConnected,
    this.signalStrengthDbm,
  });

  /// Rough 0-100 signal quality bucket for the UI gauge. Returns null when
  /// we have no real reading to derive it from.
  int? get signalQualityPercent {
    if (signalStrengthDbm == null) return null;
    // Typical Wi-Fi RSSI range is about -100 dBm (unusable) to -30 dBm (best).
    final clamped = signalStrengthDbm!.clamp(-100, -30);
    return (((clamped + 100) / 70) * 100).round();
  }

  NetworkInfoModel copyWith({
    String? ssid,
    String? bssid,
    String? routerIp,
    String? localIp,
    String? subnetMask,
    bool? isConnected,
    int? signalStrengthDbm,
  }) {
    return NetworkInfoModel(
      ssid: ssid ?? this.ssid,
      bssid: bssid ?? this.bssid,
      routerIp: routerIp ?? this.routerIp,
      localIp: localIp ?? this.localIp,
      subnetMask: subnetMask ?? this.subnetMask,
      isConnected: isConnected ?? this.isConnected,
      signalStrengthDbm: signalStrengthDbm ?? this.signalStrengthDbm,
    );
  }
}
