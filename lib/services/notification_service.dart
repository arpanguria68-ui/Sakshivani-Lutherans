import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  void Function(String payload)? _onNotificationTap;
  String? _pendingLaunchPayload;

  /// Payload captured if the app was cold-launched by tapping a notification.
  String? consumePendingLaunchPayload() {
    final String? p = _pendingLaunchPayload;
    _pendingLaunchPayload = null;
    return p;
  }

  Future<void> initialize({
    bool requestPermission = false,
    void Function(String payload)? onNotificationTap,
  }) async {
    _onNotificationTap = onNotificationTap;
    tz_data.initializeTimeZones();
    const AndroidInitializationSettings android =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings = InitializationSettings(android: android);
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final String? payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _onNotificationTap?.call(payload);
        }
      },
    );

    final NotificationAppLaunchDetails? launch =
        await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      final String? payload = launch?.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        _pendingLaunchPayload = payload;
      }
    }

    if (requestPermission) {
      await requestPermissionIfNeeded();
    }
  }

  /// Request Android 13+ runtime notification permission on demand (e.g.,
  /// after the user completes their first prayer/reading or toggles reminders).
  Future<bool> requestPermissionIfNeeded() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImpl = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return (await androidImpl?.requestNotificationsPermission()) ?? false;
  }

  /// Schedule the daily reminder at [hour]:[minute] (replaces id 1002).
  Future<void> scheduleDailyVerseReminderAt({required int hour, required int minute}) async {
    await _plugin.cancel(1002);
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'daily_verse',
      'Daily Verse',
      channelDescription: 'Daily verse and reading reminders.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const NotificationDetails details = NotificationDetails(android: androidDetails);
    final DateTime now = DateTime.now();
    DateTime next = DateTime(now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      1002,
      'Sakshi Vani',
      'आज का वचन और पठन के लिए खोलें',
      tz.TZDateTime.from(next, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '/planner',
    );
  }

  Future<void> cancelDailyVerseReminder() async {
    await _plugin.cancel(1002);
  }

  Future<void> scheduleChurchCourtesyReminder() async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'church_courtesy',
      'Church Courtesy',
      channelDescription: 'Reminders to keep phone silent during service.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);
    final DateTime now = DateTime.now();
    DateTime next = DateTime(now.year, now.month, now.day, 9, 15);
    while (next.weekday != DateTime.sunday || next.isBefore(now)) {
      next = next.add(const Duration(days: 1));
      next = DateTime(next.year, next.month, next.day, 9, 15);
    }

    await _plugin.zonedSchedule(
      1001,
      'Service Courtesy Reminder',
      'Worship time is near. Consider enabling silent mode.',
      tz.TZDateTime.from(next, tz.local),
      details,
      // A worship-time nudge doesn't need to-the-second precision; inexact
      // avoids requiring the restricted SCHEDULE_EXACT_ALARM/USE_EXACT_ALARM
      // permissions (Play Store scrutinizes those for non-alarm/calendar apps).
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: '/tab/home',
    );
  }
}
