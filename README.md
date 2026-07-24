# WiFi Manager

A Flutter/Material 3 app for inspecting and managing **your own** Wi-Fi
network — live connection info, local device discovery, a real speed test,
and a basic security summary. Built with Riverpod, clean architecture, and
a repository pattern.

> **Scope note:** this app only ever talks to (a) the subnet your phone is
> currently connected to, and (b) public speed-test endpoints for the speed
> test screen. It never scans, targets, or attempts to access any network
> or device you don't own or administer.

---

## 1. Requirements

- Flutter 3.22+ (stable channel), Dart 3.3+
- Android Studio or command-line Android SDK, `compileSdk 34`, `minSdk 26`
- A physical Android device or emulator connected to Wi-Fi (subnet
  scanning does not work over cellular data or on an emulator with NAT
  networking that doesn't expose real LAN peers)

## 2. Getting the code running

```bash
cd wifi_manager
flutter pub get
flutter run
```

If you add or change any `@HiveType`/`@HiveField` model, regenerate the
Hive adapter with:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

(`lib/models/device_model.g.dart` is checked in pre-written so the project
runs immediately without requiring a codegen step first — build_runner will
simply overwrite it if you run it.)

## 3. Building a release APK/AAB

1. Generate an upload keystore (one-time):
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` (not committed to git):
   ```
   storePassword=<your password>
   keyPassword=<your password>
   keyAlias=upload
   storeFile=/absolute/path/to/upload-keystore.jks
   ```
3. Build:
   ```bash
   flutter build appbundle --release
   # or: flutter build apk --release
   ```

If `key.properties` is absent, release builds fall back to the debug
signing config so `flutter build` still succeeds locally — replace it
before shipping to the Play Store.

## 4. Permissions this app actually requests, and why

| Permission | Why |
|---|---|
| `ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE` | Read SSID, gateway IP, local IP, connectivity state |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | Android requires this to expose Wi-Fi SSID/BSSID (an OS restriction we can't route around) |
| `INTERNET` | Subnet reachability probes + the speed test |
| `POST_NOTIFICATIONS` | "New device joined" / "unknown device" alerts on Android 13+ |

If location permission is denied, the app **does not crash** — SSID/BSSID
just show as "Unavailable" and the rest of the app keeps working normally.
Every screen that talks to the network shows a loading state and, on
failure, a Retry button (see `lib/widgets/retry_view.dart`).

## 5. Real, honestly-documented platform limitations

These are Android/network realities, not shortcuts taken in this codebase:

- **MAC addresses / manufacturer of other devices**: Android 10+ blocks
  unrooted apps from reading the ARP table or other devices' real hardware
  MAC addresses, for privacy reasons. `ScannerService` still attempts to
  read `/proc/net/arp`, and will use it when the OS/device allows it, but
  on a stock, unrooted Android 10+ device this will typically come back
  empty — the UI then shows "Not available on this Android version"
  instead of inventing a value.
- **Manufacturer lookup**: `assets/oui/oui_prefixes.json` bundles a small,
  real subset of the public IEEE OUI registry (a few dozen common
  consumer vendors) so the app works fully offline. It is **not** the
  full ~50,000-entry registry — unmatched prefixes show "Manufacturer
  unknown" rather than a guess.
- **"Connected devices" discovery**: done via real TCP-connect reachability
  probes across the /24 subnet (not simulated, not ICMP — raw ICMP ping
  needs root on Android) plus real reverse-DNS and mDNS hostname lookups.
  Devices with strict client isolation enabled on the router, or that
  don't answer on any of the probed ports, won't be discovered — this is a
  network-topology limitation, not a bug.
- **Ping / latency**: measured as a real HTTP HEAD round-trip to the
  speed-test host, since true ICMP echo isn't available to unrooted apps.
  This is documented in `SpeedTestService`.
- **Router security basics (Security Check screen)**: the app cannot read
  your router's WPA/WEP setting or admin-port state without a
  router-specific integration, so it does not claim to. It reasons only
  over what it has legitimately observed (unrecognized devices, missing
  permissions) and tells you to confirm WPA2/WPA3 + admin password
  directly in your router's own admin page.
- **Router-vendor integrations** (e.g. blocking a device from the router
  itself): not implemented in this version, because it requires
  authenticating against a specific router's own API/admin interface,
  which varies per manufacturer and per firmware. Rather than fake this,
  the feature is simply not present; renaming/favoriting/monitoring
  devices from the app side is fully implemented.

- **Auto Scan**: re-runs a real scan every 5 minutes while the app is open
  (see `DeviceScanNotifier._syncAutoScan`). It intentionally does **not**
  run while the app is closed — true background execution would require
  the `workmanager` plugin plus a foreground service/WorkManager
  constraints setup, which we left out rather than ship a toggle that
  looks like it does something in the background but doesn't.

## 6. Project structure

```
lib/
  core/            constants, permission service
  models/          NetworkInfoModel, DeviceModel (Hive)
  services/        network info, scanning, speed test, storage, notifications, OUI lookup
  repositories/     DeviceRepository, NetworkRepository — the only layer screens talk to
  providers/       Riverpod providers/state notifiers
  screens/         Splash, Home, Devices, Device Details, Scanner, Speed Test, Security, Settings
  widgets/         DeviceCard, QuickActionCard, LoadingIndicator, RetryView
  themes/          Material 3 light/dark theme
```

## 7. Testing checklist before you ship

- [ ] Run on a real device connected to Wi-Fi (emulator LAN visibility is
      limited/inconsistent depending on your virtualization setup)
- [ ] Deny location permission once to confirm the graceful fallback path
- [ ] Turn off Wi-Fi mid-scan to confirm the Retry flow appears instead of
      a crash
- [ ] Confirm nicknames/favorites survive an app restart (Hive persistence)
- [ ] Replace the placeholder `applicationId` (`com.wifimanager.app`) with
      your own reverse-domain identifier before publishing
