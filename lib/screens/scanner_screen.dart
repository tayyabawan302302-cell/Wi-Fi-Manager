import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../widgets/retry_view.dart';

class ScannerScreen extends ConsumerWidget {
  const ScannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceScanProvider);
    final progress =
        state.totalCount > 0 ? state.scannedCount / state.totalCount : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Network Scan')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            if (state.error != null && !state.isScanning)
              Expanded(
                child: RetryView(
                  message: state.error!,
                  onRetry: () => ref.read(deviceScanProvider.notifier).scan(),
                ),
              )
            else ...[
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: CircularProgressIndicator(
                        value: state.isScanning ? progress : null,
                        strokeWidth: 10,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.isScanning
                              ? '${(progress * 100).round()}%'
                              : '${state.devices.where((d) => d.isOnline).length}',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text(
                          state.isScanning ? 'scanning' : 'devices found',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                state.isScanning
                    ? 'Probing ${state.scannedCount} of ${state.totalCount} '
                        'addresses on your subnet…'
                    : 'Scans your own subnet only, using real TCP '
                        'reachability probes — no other network is ever '
                        'contacted.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed:
                    state.isScanning ? null : () => ref.read(deviceScanProvider.notifier).scan(),
                icon: const Icon(Icons.travel_explore_rounded),
                label: Text(state.isScanning ? 'Scanning…' : 'Start Scan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
