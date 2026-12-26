import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class Notifier {
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Reminders work on Android, iOS and macOS only
  static bool get supported =>
      !kIsWeb &&
      [TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS]
          .contains(defaultTargetPlatform);

  static Future<void> init() async {
    if (!supported) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
    ));
  }

  // Reminds at 9am the day before expiry. If that time has passed,
  // fires after 10 seconds (handy for your demo video).
  static Future<DateTime> schedule(int id, String name, DateTime expiry) async {
    if (!supported) throw UnsupportedError('No reminders here');
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    var at = DateTime(expiry.year, expiry.month, expiry.day - 1, 9);
    if (at.isBefore(DateTime.now())) {
      at = DateTime.now().add(const Duration(seconds: 10));
    }
    await _plugin.zonedSchedule(
      id,
      'FreshPlan reminder',
      'Eat your $name soon! It expires on ${expiry.day}/${expiry.month}.',
      tz.TZDateTime.from(at, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails('expiry', 'Expiry reminders',
            importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return at;
  }

  static Future<void> cancel(int id) async {
    if (supported) await _plugin.cancel(id);
  }
}