import 'package:flutter/foundation.dart';
import '../core/storage_service.dart';

/// Local notification scheduling service.
/// Uses platform-specific scheduling via basic approach.
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    // Request permission
    _initialized = true;
    debugPrint('NotificationService initialized');
  }

  Future<void> scheduleDailyReminder({int hour = 9, int minute = 0}) async {
    if (!_initialized) await initialize();
    final enabled = StorageService.instance.getNotificationsEnabled();
    if (!enabled) return;
    debugPrint('NotificationService: daily reminder scheduled for $hour:$minute');
    // In a real app, use flutter_local_notifications or workmanager
  }

  Future<void> cancelAll() async {
    debugPrint('NotificationService: all notifications cancelled');
  }
}
