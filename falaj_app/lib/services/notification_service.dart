import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  factory NotificationService() => _instance;
  NotificationService._internal();

  Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Muscat'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(settings, onDidReceiveNotificationResponse: (_) {});

    await _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.requestExactAlarmsPermission();
    await _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }

  Future<void> scheduleTurnNotifications({
    required int id,
    required String title,
    required String owner,
    required DateTime start,
    required int durationMinutes,
    int reminderMinutes = 30,
  }) async {
    final before = start.subtract(Duration(minutes: reminderMinutes));
    final end = start.add(Duration(minutes: durationMinutes));
    final details = NotificationDetails(
      android: const AndroidNotificationDetails(
        'falaj_channel',
        'تذكيرات الفلج',
        importance: Importance.high,
        priority: Priority.high,
        color: Color(0xFF3A5F3A),
      ),
      iOS: const DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id,
      'تذكير: $title',
      'تبقى $reminderMinutes دقيقة على ردة $owner.',
      tz.TZDateTime.from(before, tz.local),
      details,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

    await _plugin.zonedSchedule(
      id + 10000,
      'بدأ الدور',
      'حان الآن دور $owner في $title',
      tz.TZDateTime.from(start, tz.local),
      details,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

    await _plugin.zonedSchedule(
      id + 20000,
      'انتهى وقت الردة',
      'انتهى وقت ردة $owner في $title',
      tz.TZDateTime.from(end, tz.local),
      details,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }
}
