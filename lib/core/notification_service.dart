import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

/// Shows local (phone) notifications. Init from main() before runApp.
class NotificationService {
  NotificationService._();

  static NotificationService? _instance;
  static NotificationService? get instance => _instance;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'school_bus_tracker',
    'School Bus Tracker',
    description: 'Trip updates and alerts',
    importance: Importance.high,
    playSound: true,
  );

  /// Call from main() before runApp. Requests notification permission on Android 13+.
  static Future<NotificationService> init() async {
    if (_instance != null) return _instance!;
    final service = NotificationService._();
    await service._init();
    _instance = service;
    return service;
  }

  Future<void> _init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: android);
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (_) {},
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
    await _requestPermission();
  }

  Future<void> _requestPermission() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  /// Show a notification on the phone (and in the app's Alerts tab).
  Future<void> show(String title, String body) async {
    const android = AndroidNotificationDetails(
      'school_bus_tracker',
      'School Bus Tracker',
      channelDescription: 'Trip updates and alerts',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: android);
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }
}
