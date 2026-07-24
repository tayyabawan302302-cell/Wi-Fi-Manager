import '../models/device_model.dart';
import '../models/network_info_model.dart';
import '../services/network_service.dart';

class SecurityFinding {
  final String title;
  final String detail;
  final SecuritySeverity severity;
  const SecurityFinding(this.title, this.detail, this.severity);
}

enum SecuritySeverity { good, info, warning }

class SecurityReport {
  final int score; // 0-100
  final List<SecurityFinding> findings;
  const SecurityReport(this.score, this.findings);
}

class NetworkRepository {
  final NetworkService _networkService;
  NetworkRepository(this._networkService);

  Future<NetworkInfoModel> getNetworkInfo() =>
      _networkService.getCurrentNetworkInfo();

  /// Builds a security summary from data we can actually observe on-device.
  /// This intentionally does NOT attempt to probe router admin pages,
  /// crack Wi-Fi passwords, or scan devices the user doesn't own — it only
  /// reasons over what the app already legitimately discovered about the
  /// user's own network.
  SecurityReport buildSecurityReport({
    required NetworkInfoModel network,
    required List<DeviceModel> devices,
  }) {
    final findings = <SecurityFinding>[];
    var score = 100;

    final unnamedUnknown =
        devices.where((d) => d.customName == null && d.manufacturer == null);
    if (unnamedUnknown.isNotEmpty) {
      final count = unnamedUnknown.length;
      score -= (count * 5).clamp(0, 25);
      findings.add(SecurityFinding(
        '$count unrecognized device${count == 1 ? '' : 's'} on your network',
        'These devices don\'t match a known vendor prefix and haven\'t been '
            'named. Review them in Connected Devices — rename the ones you '
            'recognize so future scans flag only genuinely new devices.',
        SecuritySeverity.warning,
      ));
    } else {
      findings.add(const SecurityFinding(
        'All visible devices are recognized',
        'Every device this scan found either matches a known vendor or has '
            'been named by you.',
        SecuritySeverity.good,
      ));
    }

    if (network.ssid == null) {
      findings.add(const SecurityFinding(
        'Network name unavailable',
        'Grant location permission so the app can read your SSID and give '
            'more complete network details.',
        SecuritySeverity.info,
      ));
      score -= 5;
    }

    findings.add(const SecurityFinding(
      'Router admin settings',
      'This app cannot read your router\'s WPA/WEP setting or open admin '
          'ports without router-specific API support. Check your router\'s '
          'own admin page to confirm WPA2/WPA3 is enabled and the default '
          'admin password has been changed.',
      SecuritySeverity.info,
    ));

    return SecurityReport(score.clamp(0, 100), findings);
  }
}
