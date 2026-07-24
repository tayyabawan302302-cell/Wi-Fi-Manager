import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(darkModeProvider);
    final notifications = ref.watch(notificationsEnabledProvider);
    final autoScan = ref.watch(autoScanEnabledProvider);
    final storage = ref.read(storageServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          SwitchListTile(
            title: const Text('Dark Mode'),
            value: darkMode,
            onChanged: (value) {
              ref.read(darkModeProvider.notifier).state = value;
              storage.setDarkMode(value);
            },
          ),
          const _SectionHeader('Alerts'),
          SwitchListTile(
            title: const Text('Notifications'),
            subtitle: const Text('New device joined / unknown device detected'),
            value: notifications,
            onChanged: (value) {
              ref.read(notificationsEnabledProvider.notifier).state = value;
              storage.setNotificationsEnabled(value);
            },
          ),
          SwitchListTile(
            title: const Text('Auto Scan'),
            subtitle: const Text(
              'Re-scan every 5 minutes while the app is open '
              '(does not run while the app is closed)',
            ),
            value: autoScan,
            onChanged: (value) {
              ref.read(autoScanEnabledProvider.notifier).state = value;
              storage.setAutoScanEnabled(value);
            },
          ),
          const _SectionHeader('About'),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final version = snapshot.data?.version ?? '—';
              return ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('About WiFi Manager'),
                subtitle: Text('Version $version'),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'WiFi Manager',
                  applicationVersion: version,
                  applicationLegalese:
                      'WiFi Manager only inspects and manages the network '
                      'you are currently connected to. It never attempts to '
                      'access, scan, or control networks you do not own or '
                      'administer.',
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            onTap: () => _showPrivacyPolicy(context),
          ),
        ],
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'WiFi Manager stores device nicknames, favorites, and app '
            'preferences locally on your device only — nothing is uploaded '
            'to any server we operate.\n\n'
            'Network scanning is limited to the local subnet of the Wi-Fi '
            'network your device is currently connected to. The app never '
            'attempts to reach, scan, or exploit any device or network you '
            'do not have authorization to manage.\n\n'
            'The Speed Test feature sends and receives data to public, '
            'third-party test servers solely to measure throughput; no '
            'personal data is included in that traffic.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}
