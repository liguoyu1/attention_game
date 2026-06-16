import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzData;
import '../core/storage_service.dart';

/// Local notification scheduling service.
/// Uses flutter_local_notifications + timezone for daily reminders.
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize timezone data (needed for zonedSchedule)
    tzData.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    try {
      await _plugin.initialize(settings: settings);
      _initialized = true;
      debugPrint('NotificationService initialized');
    } catch (e) {
      debugPrint('NotificationService init failed: $e');
    }
  }

  /// Schedules a daily notification at [hour]:[minute].
  /// Uses platform-native zoned scheduling for reliability.
  Future<void> scheduleDailyReminder({int hour = 9, int minute = 0}) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;

    final enabled = StorageService.instanceOrNull?.getNotificationsEnabled() ?? true;
    if (!enabled) return;

    // Cancel existing to avoid duplicates
    await cancelAll();

    const androidDetails = AndroidNotificationDetails(
      'daily_reminder',
      '每日提醒',
      channelDescription: '每天提醒你进行注意力训练',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    // Compute next occurrence using local timezone
    final now = DateTime.now();
    final local = tz.local;
    var scheduledDate = tz.TZDateTime(local, now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: 0,
      title: '注意力训练',
      body: '是时候进行今天的注意力训练了！',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
    debugPrint('NotificationService: daily reminder scheduled at $hour:$minute');
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    debugPrint('NotificationService: all notifications cancelled');
  }
}
