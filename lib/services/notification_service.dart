import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Fires real local notifications — no simulated/demo notifications are
/// ever scheduled. Callers only invoke [notifyNewDevice] /
/// [notifyUnknownDevice] when a scan has genuinely just found that device.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings);

    const channel = AndroidNotificationChannel(
      'wifi_manager_devices',
      'Device Alerts',
      description: 'Notifies about new or unknown devices on your network.',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> notifyNewDevice(String displayName, String ip) => _show(
        id: ip.hashCode,
        title: 'New device connected',
        body: '$displayName ($ip) just joined your network.',
      );

  Future<void> notifyUnknownDevice(String ip) => _show(
        id: ip.hashCode,
        title: 'Unrecognized device detected',
        body: 'An unknown device ($ip) is on your network. Review it in '
            'Connected Devices.',
      );

  Future<void> _show({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'wifi_manager_devices',
      'Device Alerts',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(id, title, body, details);
  }
}
