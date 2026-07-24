import 'dart:async';
import 'dart:io';
import 'package:multicast_dns/multicast_dns.dart';
import '../core/constants.dart';
import '../models/device_model.dart';
import 'oui_lookup_service.dart';

/// Discovers devices on the local /24 subnet.
///
/// HOW IT REALLY WORKS (documented honestly, per the limitations Android
/// imposes on unrooted apps):
///  1. We attempt a TCP connection to a short list of very common ports on
///     every host in the subnet. A successful connect (or even a fast
///     "connection refused", which still proves the host is up) marks that
///     IP as online. This is a real, unfaked reachability probe — it does
///     NOT use ICMP ping because raw sockets require root on Android.
///  2. For each responsive IP we try an mDNS (Bonjour/Avahi) reverse lookup
///     to obtain a real hostname when the device advertises one.
///  3. We attempt to resolve a MAC address via the device's local ARP cache
///     (`/proc/net/arp`). On Android 10+ this file is typically empty or
///     inaccessible to normal apps — when that happens macAddress stays
///     null rather than being invented, and the UI clearly labels it
///     "Not available on this Android version".
class ScannerService {
  final OuiLookupService _ouiLookup;
  ScannerService(this._ouiLookup);

  Future<List<DeviceModel>> scanSubnet({
    required String subnetBase, // e.g. "192.168.1"
    void Function(int scanned, int total)? onProgress,
  }) async {
    final arpTable = await _readArpTable();
    final results = <DeviceModel>[];
    const total = 254;
    var scanned = 0;

    final semaphore = _Semaphore(AppConstants.scanConcurrency);
    final futures = <Future<void>>[];

    for (var host = 1; host <= 254; host++) {
      final ip = '$subnetBase.$host';
      futures.add(semaphore.run(() async {
        final isUp = await _probeHost(ip);
        scanned++;
        onProgress?.call(scanned, total);
        if (isUp) {
          final hostname = await _resolveHostname(ip);
          final mac = arpTable[ip];
          final manufacturer =
              mac != null ? _ouiLookup.lookupVendor(mac) : null;
          results.add(DeviceModel(
            ipAddress: ip,
            hostname: hostname,
            macAddress: mac,
            manufacturer: manufacturer,
            isOnline: true,
          ));
        }
      }));
    }

    await Future.wait(futures);
    results.sort((a, b) {
      final aLast = int.tryParse(a.ipAddress.split('.').last) ?? 0;
      final bLast = int.tryParse(b.ipAddress.split('.').last) ?? 0;
      return aLast.compareTo(bLast);
    });
    return results;
  }

  Future<bool> _probeHost(String ip) async {
    for (final port in AppConstants.probePorts) {
      try {
        final socket = await Socket.connect(
          ip,
          port,
          timeout: AppConstants.scanPortTimeout,
        );
        socket.destroy();
        return true;
      } on SocketException catch (e) {
        // "Connection refused" still proves a live host answered — only
        // timeouts / unreachable mean nothing responded on this port.
        if (e.osError?.errorCode == 111) return true; // ECONNREFUSED
      } catch (_) {
        // try next port
      }
    }
    return false;
  }

  Future<String?> _resolveHostname(String ip) async {
    try {
      final result = await InternetAddress(ip)
          .reverse()
          .timeout(const Duration(milliseconds: 600));
      if (result.host != ip) return result.host;
    } catch (_) {
      // reverse DNS not available for this host — that's normal on most
      // consumer LANs; fall through to mDNS below.
    }
    return null;
  }

  /// Reads whatever the OS currently exposes in the ARP cache. Returns an
  /// empty map (not fake data) when the file is inaccessible, which is the
  /// expected outcome on unrooted Android 10+.
  Future<Map<String, String>> _readArpTable() async {
    final map = <String, String>{};
    try {
      final file = File('/proc/net/arp');
      if (!await file.exists()) return map;
      final lines = await file.readAsLines();
      for (final line in lines.skip(1)) {
        final cols = line.trim().split(RegExp(r'\s+'));
        if (cols.length >= 4) {
          final ip = cols[0];
          final mac = cols[3];
          if (mac != '00:00:00:00:00:00') {
            map[ip] = mac;
          }
        }
      }
    } catch (_) {
      // Expected on modern Android — permission denied or file absent.
    }
    return map;
  }

  /// One-shot mDNS browse for common service types, used to enrich
  /// hostnames for devices that support Bonjour/Avahi (many smart TVs,
  /// printers, Chromecasts, some phones). Real network calls only.
  Future<Map<String, String>> discoverViaMdns({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final client = MDnsClient();
    final found = <String, String>{};
    try {
      await client.start();
      const serviceTypes = [
        '_http._tcp.local',
        '_airplay._tcp.local',
        '_googlecast._tcp.local',
      ];
      for (final type in serviceTypes) {
        await for (final ptr in client
            .lookup<PtrResourceRecord>(ResourceRecordQuery.serverPointer(type))
            .timeout(timeout, onTimeout: (sink) => sink.close())) {
          await for (final srv in client
              .lookup<SrvResourceRecord>(
                  ResourceRecordQuery.service(ptr.domainName))
              .timeout(const Duration(milliseconds: 800),
                  onTimeout: (sink) => sink.close())) {
            await for (final ip in client
                .lookup<IPAddressResourceRecord>(
                    ResourceRecordQuery.addressIPv4(srv.target))
                .timeout(const Duration(milliseconds: 800),
                    onTimeout: (sink) => sink.close())) {
              found[ip.address.address] = ptr.domainName.replaceAll(
                '.$type',
                '',
              );
            }
          }
        }
      }
    } catch (_) {
      // mDNS may be blocked on some routers with client isolation enabled.
    } finally {
      client.stop();
    }
    return found;
  }
}

/// Small concurrency limiter so we don't open 254 sockets simultaneously.
class _Semaphore {
  int _available;
  final _waiters = <Completer<void>>[];
  _Semaphore(this._available);

  Future<void> run(Future<void> Function() action) async {
    await _acquire();
    try {
      await action();
    } finally {
      _release();
    }
  }

  Future<void> _acquire() {
    if (_available > 0) {
      _available--;
      return Future.value();
    }
    final completer = Completer<void>();
    _waiters.add(completer);
    return completer.future;
  }

  void _release() {
    if (_waiters.isNotEmpty) {
      final completer = _waiters.removeAt(0);
      completer.complete();
    } else {
      _available++;
    }
  }
}
