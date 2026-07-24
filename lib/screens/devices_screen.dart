import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/device_model.dart';
import '../providers/app_providers.dart';
import '../widgets/device_card.dart';
import '../widgets/retry_view.dart';
import 'device_details_screen.dart';

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  @override
  void initState() {
    super.initState();
    // Kick off a scan on first entry if we have no known devices yet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(deviceScanProvider);
      if (state.devices.isEmpty && !state.isScanning) {
        ref.read(deviceScanProvider.notifier).scan();
      }
    });
  }

  Future<void> _rename(DeviceModel device) async {
    final controller = TextEditingController(text: device.customName ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename device'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Dad Phone, Living Room TV',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await ref.read(deviceScanProvider.notifier).rename(device, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deviceScanProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Connected Devices')),
      body: Builder(builder: (context) {
        if (state.error != null && state.devices.isEmpty) {
          return RetryView(
            message: state.error!,
            onRetry: () => ref.read(deviceScanProvider.notifier).scan(),
          );
        }
        if (state.devices.isEmpty) {
          return state.isScanning
              ? _ScanningBanner(state: state)
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wifi_find_rounded,
                            size: 56,
                            color: Theme.of(context).colorScheme.outline),
                        const SizedBox(height: 12),
                        const Text('No devices discovered yet.'),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () =>
                              ref.read(deviceScanProvider.notifier).scan(),
                          child: const Text('Scan now'),
                        ),
                      ],
                    ),
                  ),
                );
        }

        return RefreshIndicator(
          onRefresh: () => ref.read(deviceScanProvider.notifier).scan(),
          child: Column(
            children: [
              if (state.isScanning) _ScanningBanner(state: state),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.devices.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final device = state.devices[index];
                    return DeviceCard(
                      device: device,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DeviceDetailsScreen(device: device),
                        ),
                      ),
                      onRename: () => _rename(device),
                      onToggleFavorite: () => ref
                          .read(deviceScanProvider.notifier)
                          .toggleFavorite(device),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _ScanningBanner extends StatelessWidget {
  final dynamic state;
  const _ScanningBanner({required this.state});

  @override
  Widget build(BuildContext context) {
    final progress =
        state.totalCount > 0 ? state.scannedCount / state.totalCount : 0.0;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 8),
          Text('Scanning… ${state.scannedCount}/${state.totalCount}'),
        ],
      ),
    );
  }
}
