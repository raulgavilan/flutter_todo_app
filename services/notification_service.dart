// lib/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz; // Import timezone
import '../models/task.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initializeNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initSettings);
  }

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = now.add(Duration(seconds: 10));

    print('in... scheduleReminder ..... ');

    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder_channel_id',
          'Daily Reminder',
          channelDescription: 'Reminder to complety daily habits',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
    );
  }

  Future<void> scheduleNotification(Task task) async {
    if (task.notificationTime == null || task.isCompleted) {
      await cancelNotification(task.id);
      return;
    }

    print('in... scheduleNotification ..... ');
    final now = DateTime.now();
    final scheduledDate = DateTime(
      task.dueDate!.year,
      task.dueDate!.month,
      task.dueDate!.day,
      task.notificationTime!.hour,
      task.notificationTime!.minute,
    );

    print(" scheduledDate .....");
    print(scheduledDate.toIso8601String());

    if (scheduledDate.isBefore(now)) {
      await cancelNotification(task.id);
      return;
    }

    print('in 2... scheduleNotification ..... ');
    print(tz.local);

    // Convert to a TZDateTime for the local timezone
    final tz.TZDateTime finalScheduledTime = tz.TZDateTime.from(
      scheduledDate,
      tz.local,
    );

    print(" finalScheduledTime .....");
    print(finalScheduledTime.toIso8601String());

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'task_notifications',
          'Task Reminders',
          channelDescription: 'Channel for task due date reminders',
          importance: Importance.max,
          priority: Priority.high,
        );
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.zonedSchedule(
      task.id.hashCode, // Unique ID for the notification
      'Task Due Soon: ${task.description}',
      //'This task is due at ${task.notificationTime!.format(now.toLocal() as BuildContext)}.',
      //'This task is due at ' ||  DateFormat('MMM d, yyyy HH:mm').format(task.dueDate).',
      //'This task is due at ${task.dueDate!.format(now.toLocal())}.',
      'This task is due at: ${DateFormat('MMM d, yyyy').format(task.dueDate!)}',

      finalScheduledTime,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
    );
  }

  Future<void> cancelNotification(String taskId) async {
    await _notificationsPlugin.cancel(taskId.hashCode);
  }

  Future<void> showInstantNotification() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'instant_notification_channel',
          'Instant Notifications',
          channelDescription: 'Channel for instant notifications',
          importance: Importance.high,
        );
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      0, // Notification ID
      'Button Pressed!',
      'This is an instant notification fired by the button.',
      notificationDetails,
      payload: 'instant_notification_payload',
    );
  }

  // UPDATED: This method now correctly prints pending notifications

  Future<void> printPendingNotifications() async {
    final List<PendingNotificationRequest> pendingRequests =
        await _notificationsPlugin.pendingNotificationRequests();

    print('Pending Notifications:');
    if (pendingRequests.isEmpty) {
      print('  No pending notifications found.');
    } else {
      for (var request in pendingRequests) {
        print(
          '  - ID: ${request.id}, Title: ${request.title}, Body: ${request}',
        );
        if (request.payload != null) {
          print('    - Payload: ${request.payload}');
        }
      }
    }
  }
}
