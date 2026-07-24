import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/network_info_model.dart';

/// Reads real Wi-Fi connection details from the OS. Every field is sourced
/// live — nothing here is hardcoded or simulated. If the platform can't
/// provide a value (missing permission, unsupported OS version, not
/// connected), the corresponding field is simply null.
class NetworkService {
  final NetworkInfo _networkInfo = NetworkInfo();

  Future<NetworkInfoModel> getCurrentNetworkInfo() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    final isWifi = connectivityResult.contains(ConnectivityResult.wifi);

    String? ssid;
    String? bssid;
    String? routerIp;
    String? localIp;
    String? subnetMask;

    if (isWifi) {
      try {
        ssid = await _networkInfo.getWifiName(); // may require location perm
        // Strip surrounding quotes some OEMs add to SSID.
        if (ssid != null) {
          ssid = ssid.replaceAll('"', '');
        }
      } catch (_) {
        ssid = null;
      }
      try {
        bssid = await _networkInfo.getWifiBSSID();
      } catch (_) {
        bssid = null;
      }
      try {
        routerIp = await _networkInfo.getWifiGatewayIP();
      } catch (_) {
        routerIp = null;
      }
      try {
        localIp = await _networkInfo.getWifiIP();
      } catch (_) {
        localIp = null;
      }
      try {
        subnetMask = await _networkInfo.getWifiSubmask();
      } catch (_) {
        subnetMask = null;
      }
    }

    return NetworkInfoModel(
      ssid: ssid,
      bssid: bssid,
      routerIp: routerIp,
      localIp: localIp,
      subnetMask: subnetMask,
      isConnected: isWifi,
      // Android's public API surface does not expose live RSSI without
      // deprecated/privileged APIs removed in recent versions, so we do not
      // fabricate a number here. Left null unless a future platform channel
      // adds real support.
      signalStrengthDbm: null,
    );
  }

  Stream<ConnectivityResult> connectivityChanges() =>
      Connectivity().onConnectivityChanged.map(
            (results) => results.isNotEmpty ? results.first : ConnectivityResult.none,
          );

  /// Derives the /24 subnet base (e.g. 192.168.1) from the device's own IP.
  /// Returns null if we don't have a usable local IP.
  String? subnetBaseFromLocalIp(String? localIp) {
    if (localIp == null) return null;
    final parts = localIp.split('.');
    if (parts.length != 4) return null;
    return '${parts[0]}.${parts[1]}.${parts[2]}';
  }
}
