import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../repositories/network_repository.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/retry_view.dart';

class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final networkInfoAsync = ref.watch(networkInfoProvider);
    final deviceState = ref.watch(deviceScanProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Security Check')),
      body: networkInfoAsync.when(
        loading: () => const LoadingIndicator(label: 'Analyzing network…'),
        error: (err, _) => RetryView(
          message: 'Could not analyze your network.',
          onRetry: () => ref.invalidate(networkInfoProvider),
        ),
        data: (network) {
          final report = ref.read(networkRepositoryProvider).buildSecurityReport(
                network: network,
                devices: deviceState.devices,
              );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: CircularProgressIndicator(
                              value: report.score / 100,
                              strokeWidth: 10,
                              color: _scoreColor(report.score),
                              backgroundColor:
                                  _scoreColor(report.score).withOpacity(0.12),
                            ),
                          ),
                          Text(
                            '${report.score}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Security Score',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ...report.findings.map((f) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Icon(
                        _severityIcon(f.severity),
                        color: _severityColor(f.severity),
                      ),
                      title: Text(f.title,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(f.detail),
                      ),
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  IconData _severityIcon(SecuritySeverity s) {
    switch (s) {
      case SecuritySeverity.good:
        return Icons.check_circle_rounded;
      case SecuritySeverity.warning:
        return Icons.warning_rounded;
      case SecuritySeverity.info:
        return Icons.info_rounded;
    }
  }

  Color _severityColor(SecuritySeverity s) {
    switch (s) {
      case SecuritySeverity.good:
        return Colors.green;
      case SecuritySeverity.warning:
        return Colors.orange;
      case SecuritySeverity.info:
        return Colors.blue;
    }
  }
}
