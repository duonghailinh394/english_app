import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  /// Khởi tạo hệ thống thông báo cục bộ
  static Future<void> init() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();
      
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      await _notificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (kDebugMode) {
            print("🔔 Notification clicked with payload: ${response.payload}");
          }
        },
      );

      _isInitialized = true;
    } catch (e) {
      if (kDebugMode) {
        print("❌ Error initializing NotificationService: $e");
      }
    }
  }

  /// Lên lịch thông báo nhắc nhở Streak hằng ngày vào một khung giờ cố định (Mặc định 20:00)
  static Future<void> scheduleStreakReminder({int hour = 20, int minute = 0}) async {
    if (!_isInitialized) await init();

    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'streak_reminder_channel',
        'Nhắc Nhở Ngọn Lửa Streak',
        channelDescription: 'Thông báo nhắc nhở học tập mỗi ngày để giữ vững chuỗi Streak phản xạ',
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'ticker',
      );

      const NotificationDetails platformDetails =
          NotificationDetails(android: androidDetails);

      // Tính toán thời gian thông báo tiếp theo
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      // Sử dụng zonedSchedule để lên lịch định kỳ mỗi ngày
      await _notificationsPlugin.zonedSchedule(
        0,
        '🔥 Ngọn lửa Streak của bạn sắp tắt!',
        'Hãy dành ra 5 phút luyện tập phản xạ ngay hôm nay để giữ vững phong độ nhé!',
        scheduledDate,
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      if (kDebugMode) {
        print("⏰ Streak reminder successfully scheduled for $hour:$minute daily.");
      }
    } catch (e) {
      if (kDebugMode) {
        print("❌ Error scheduling notification: $e");
      }
    }
  }

  /// Hủy toàn bộ thông báo đang chờ
  static Future<void> cancelAllNotifications() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (_) {}
  }
}