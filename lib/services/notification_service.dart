import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/task_item.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    _initialized = true;
  }

  static Future<void> syncAllTaskReminders(List<TaskItem> tasks) async {
    try {
      await init();
      await _plugin.cancelAll();
      for (final task in tasks) {
        await scheduleForTask(task);
      }
    } catch (e) {
      debugPrint('Notification sync error: $e');
    }
  }

  static Future<void> scheduleForTask(TaskItem task) async {
    if (task.isDone || task.reminderMinutesBefore == null) {
      await _plugin.cancel(task.notificationId);
      return;
    }

    final triggerTime = task.dueDate
        .subtract(Duration(minutes: task.reminderMinutesBefore!));
    if (!triggerTime.isAfter(DateTime.now())) return;

    final subjectPrefix =
    (task.courseCode != null && task.courseCode!.isNotEmpty)
        ? '${task.courseCode} · '
        : '';
    final leadText = _leadDescription(task.reminderMinutesBefore!);
    final title = '$subjectPrefix${task.title}';
    final body = '${task.type} $leadText';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'amizone_task_reminders',
        'Task Reminders',
        channelDescription: 'Reminders for upcoming assignments and tests',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    final tzTime = tz.TZDateTime.from(triggerTime.toUtc(), tz.UTC);

    try {
      await _plugin.zonedSchedule(
        task.notificationId,
        title,
        body,
        tzTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      // Graceful fallback if Exact Alarm permission wasn't granted yet
      await _plugin.zonedSchedule(
        task.notificationId,
        title,
        body,
        tzTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  static String _leadDescription(int mins) {
    if (mins == 0) return 'is due right now';
    if (mins < 60) return 'due in $mins minutes';
    if (mins == 60) return 'due in 1 hour';
    if (mins == 1440) return 'due tomorrow';
    return 'due in ${mins ~/ 60} hours';
  }
}