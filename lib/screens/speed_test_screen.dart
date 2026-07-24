import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/app_providers.dart';
import '../widgets/retry_view.dart';

class SpeedTestScreen extends ConsumerWidget {
  const SpeedTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(speedTestProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Speed Test')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (state.error != null)
              Expanded(
                child: RetryView(
                  message: state.error!,
                  onRetry: () => ref.read(speedTestProvider.notifier).run(),
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      _Gauge(
                        label: 'Download',
                        unit: 'Mbps',
                        value: state.downloadMbps,
                        max: 200,
                        color: Colors.blue,
                        isActive: state.isRunning && state.phase == 'download',
                        progress: state.phase == 'download' ? state.phaseProgress : null,
                      ),
                      const SizedBox(height: 20),
                      _Gauge(
                        label: 'Upload',
                        unit: 'Mbps',
                        value: state.uploadMbps,
                        max: 100,
                        color: Colors.orange,
                        isActive: state.isRunning && state.phase == 'upload',
                        progress: state.phase == 'upload' ? state.phaseProgress : null,
                      ),
                      const SizedBox(height: 20),
                      _Gauge(
                        label: 'Ping',
                        unit: 'ms',
                        value: state.pingMs?.toDouble(),
                        max: 300,
                        color: Colors.green,
                        isActive: state.isRunning && state.phase == 'ping',
                        lowerIsBetter: true,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: state.isRunning
                  ? null
                  : () => ref.read(speedTestProvider.notifier).run(),
              icon: const Icon(Icons.speed_rounded),
              label: Text(state.isRunning
                  ? 'Testing (${state.phase})…'
                  : 'Start Speed Test'),
            ),
            const SizedBox(height: 8),
            Text(
              'Measures real throughput against a public test server. '
              'Results vary with server load, same as any speed test app.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Gauge extends StatelessWidget {
  final String label;
  final String unit;
  final double? value;
  final double max;
  final Color color;
  final bool isActive;
  final double? progress;
  final bool lowerIsBetter;

  const _Gauge({
    required this.label,
    required this.unit,
    required this.value,
    required this.max,
    required this.color,
    this.isActive = false,
    this.progress,
    this.lowerIsBetter = false,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = value ?? 0;
    final ratio = (displayValue / max).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 90,
              height: 90,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      startDegreeOffset: -90,
                      sectionsSpace: 0,
                      centerSpaceRadius: 32,
                      sections: [
                        PieChartSectionData(
                          value: isActive ? (progress ?? 0) * 100 : ratio * 100,
                          color: color,
                          radius: 12,
                          showTitle: false,
                        ),
                        PieChartSectionData(
                          value: 100 -
                              (isActive ? (progress ?? 0) * 100 : ratio * 100),
                          color: color.withOpacity(0.12),
                          radius: 12,
                          showTitle: false,
                        ),
                      ],
                    ),
                  ),
                  if (isActive)
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(
                      label == 'Download'
                          ? Icons.arrow_downward_rounded
                          : label == 'Upload'
                              ? Icons.arrow_upward_rounded
                              : Icons.podcasts_rounded,
                      color: color,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    value == null ? '—' : '${displayValue.toStringAsFixed(1)} $unit',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
