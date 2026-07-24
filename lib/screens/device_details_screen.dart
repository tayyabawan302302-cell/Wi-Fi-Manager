import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import '../models/device_model.dart';

class DeviceDetailsScreen extends StatelessWidget {
  final DeviceModel device;
  const DeviceDetailsScreen({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    final dateFormat = intl.DateFormat('MMM d, y · h:mm a');
    return Scaffold(
      appBar: AppBar(title: Text(device.displayName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _DetailRow(label: 'Custom Name', value: device.customName ?? 'Not set'),
                  _DetailRow(label: 'Original Name', value: device.hostname ?? 'Unknown'),
                  _DetailRow(label: 'Manufacturer', value: device.manufacturer ?? 'Unknown'),
                  _DetailRow(label: 'IP Address', value: device.ipAddress),
                  _DetailRow(
                    label: 'MAC Address',
                    value: device.macAddress ??
                        'Not available on this Android version',
                  ),
                  _DetailRow(
                    label: 'Status',
                    value: device.isOnline ? 'Online' : 'Offline',
                  ),
                  _DetailRow(
                    label: 'Last Seen',
                    value: dateFormat.format(device.lastSeen),
                  ),
                  _DetailRow(
                    label: 'First Seen',
                    value: dateFormat.format(device.firstSeen),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (device.macAddress == null)
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Android 10 and later block apps from reading other '
                  'devices\' real MAC addresses for privacy reasons. This '
                  'is a platform restriction, not a bug — the manufacturer '
                  'and MAC fields will stay empty for this device unless '
                  'your OS exposes ARP data.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
