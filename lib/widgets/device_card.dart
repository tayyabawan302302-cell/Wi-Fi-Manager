import 'package:flutter/material.dart';
import '../models/device_model.dart';

class DeviceCard extends StatelessWidget {
  final DeviceModel device;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onToggleFavorite;

  const DeviceCard({
    super.key,
    required this.device,
    required this.onTap,
    required this.onRename,
    required this.onToggleFavorite,
  });

  IconData get _typeIcon {
    switch (device.deviceTypeGuess) {
      case 'Phone':
        return Icons.smartphone_rounded;
      case 'Tablet':
        return Icons.tablet_mac_rounded;
      case 'TV / Media':
        return Icons.tv_rounded;
      case 'Computer':
        return Icons.laptop_mac_rounded;
      case 'Printer':
        return Icons.print_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = device.isOnline ? Colors.green : scheme.outline;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: scheme.primary.withOpacity(0.12),
                    child: Icon(_typeIcon, color: scheme.primary),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).cardColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            device.displayName,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (device.isFavorite)
                          Icon(Icons.star_rounded,
                              color: Colors.amber.shade600, size: 20),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.manufacturer ?? "Manufacturer unknown"} · '
                      '${device.ipAddress}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (value) {
                  if (value == 'rename') onRename();
                  if (value == 'favorite') onToggleFavorite();
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(
                    value: 'favorite',
                    child: Text(device.isFavorite
                        ? 'Remove favorite'
                        : 'Add favorite'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
