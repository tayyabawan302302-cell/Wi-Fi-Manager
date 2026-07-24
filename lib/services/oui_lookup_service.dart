import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Looks up a MAC address's vendor using a bundled, offline subset of the
/// public IEEE OUI registry (assets/oui/oui_prefixes.json).
///
/// HONEST LIMITATION: this bundled table only covers a few dozen common
/// consumer vendors, not the full ~50,000-entry IEEE registry, to keep the
/// app lightweight and to avoid depending on a live third-party API. When
/// a MAC's prefix isn't in the table, [lookupVendor] returns null and the
/// UI shows "Manufacturer unknown" rather than guessing.
class OuiLookupService {
  Map<String, String> _table = {};
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final raw =
          await rootBundle.loadString('assets/oui/oui_prefixes.json');
      final decoded = json.decode(raw) as Map<String, dynamic>;
      _table = decoded.map((k, v) => MapEntry(k.toUpperCase(), v as String));
    } catch (_) {
      _table = {};
    }
    _loaded = true;
  }

  String? lookupVendor(String macAddress) {
    if (macAddress.length < 8) return null;
    final prefix = macAddress.substring(0, 8).toUpperCase();
    return _table[prefix];
  }
}
