import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/quick_action_card.dart';
import '../widgets/retry_view.dart';
import 'devices_screen.dart';
import 'scanner_screen.dart';
import 'speed_test_screen.dart';
import 'security_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensurePermission());
  }

  Future<void> _ensurePermission() async {
    final permissionService = ref.read(permissionServiceProvider);
    final granted = await permissionService.requestLocationPermission();
    if (granted) {
      ref.invalidate(networkInfoProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final networkInfoAsync = ref.watch(networkInfoProvider);
    final deviceState = ref.watch(deviceScanProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('WiFi Manager')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(networkInfoProvider);
          await ref.read(deviceScanProvider.notifier).scan();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            networkInfoAsync.when(
              loading: () => const SizedBox(
                height: 160,
                child: LoadingIndicator(label: 'Reading network info…'),
              ),
              error: (err, _) => SizedBox(
                height: 160,
                child: RetryView(
                  message: 'Could not read network info.',
                  onRetry: () => ref.invalidate(networkInfoProvider),
                ),
              ),
              data: (info) => _NetworkStatusCard(
                info: info,
                deviceCount: deviceState.devices.where((d) => d.isOnline).length,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Quick Actions',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                QuickActionCard(
                  icon: Icons.devices_rounded,
                  label: 'Connected Devices',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const DevicesScreen())),
                ),
                QuickActionCard(
                  icon: Icons.travel_explore_rounded,
                  label: 'Network Scan',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ScannerScreen())),
                ),
                QuickActionCard(
                  icon: Icons.speed_rounded,
                  label: 'Speed Test',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SpeedTestScreen())),
                ),
                QuickActionCard(
                  icon: Icons.shield_rounded,
                  label: 'Security Check',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SecurityScreen())),
                ),
              ],
            ),
            const SizedBox(height: 12),
            QuickActionCard(
              icon: Icons.settings_rounded,
              label: 'Settings',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetworkStatusCard extends StatelessWidget {
  final dynamic info; // NetworkInfoModel
  final int deviceCount;
  const _NetworkStatusCard({required this.info, required this.deviceCount});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  info.isConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  color: info.isConnected ? scheme.primary : scheme.error,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    info.ssid ?? (info.isConnected
                        ? 'Wi-Fi (name unavailable)'
                        : 'Not connected'),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (info.isConnected ? Colors.green : scheme.error)
                        .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    info.isConnected ? 'Connected' : 'Offline',
                    style: TextStyle(
                      color: info.isConnected ? Colors.green.shade700 : scheme.error,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            _InfoRow(label: 'Router IP', value: info.routerIp ?? 'Unavailable'),
            _InfoRow(label: 'Local IP', value: info.localIp ?? 'Unavailable'),
            _InfoRow(
              label: 'Devices online',
              value: deviceCount > 0 ? '$deviceCount' : 'Run a scan',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
