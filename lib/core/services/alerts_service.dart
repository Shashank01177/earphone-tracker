import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AlertsService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
  }
  bool get _isQuiet { final h = DateTime.now().hour; return h >= 22 || h < 8; }
  Future<void> showVolumeAlert(double volume, int minutes) async {
    if (_isQuiet) return;
    await _plugin.show(1,'⚠️ Volume Too High',
      'At ${volume.toStringAsFixed(0)}% for $minutes min — lower it to protect hearing.',
      const NotificationDetails(android: AndroidNotificationDetails('vol','Volume Alerts',channelDescription:'High volume warnings',importance:Importance.high,priority:Priority.high)));
  }
  Future<void> showDailyLimitAlert(double hours) async {
    if (_isQuiet) return;
    await _plugin.show(2,'📅 Daily Limit Reached',
      '${hours.toStringAsFixed(1)}h of earphone use today. Take a break!',
      const NotificationDetails(android: AndroidNotificationDetails('daily','Daily Alerts',channelDescription:'Daily usage alerts')));
  }
}
final alertsServiceProvider = Provider<AlertsService>((ref) => throw UnimplementedError());
