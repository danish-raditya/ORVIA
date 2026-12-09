import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/task.dart';

class ReminderService {
  static final ReminderService _instance = ReminderService._internal();
  factory ReminderService() => _instance;
  ReminderService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionGranted = false;

  bool get isPermissionGranted => _permissionGranted;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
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
      await _plugin.initialize(settings);
      await requestPermissions();
      _initialized = true;
    } catch (e) {
      debugPrint('ReminderService init warning: $e');
    }
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        _permissionGranted = granted ?? false;
        return _permissionGranted;
      }
      _permissionGranted = true;
      return true;
    } catch (e) {
      debugPrint('Permission request warning: $e');
      return false;
    }
  }

  int _notificationIdForTask(String taskId) => taskId.hashCode & 0x7FFFFFFF;

  Future<bool> scheduleTaskReminder({
    required TaskItem task,
    required String activityName,
    required bool isReminderEnabledInSettings,
  }) async {
    await cancelTaskReminder(task.id);

    if (!isReminderEnabledInSettings ||
        task.deadline == null ||
        task.status == TaskStatus.completed) {
      return false;
    }

    final now = DateTime.now();
    if (task.deadline!.isBefore(now)) return false;

    // Jadwalkan pengingat 1 jam sebelum deadline (atau pada waktu deadline jika kurang dari 1 jam lagi)
    DateTime scheduledDate = task.deadline!.subtract(const Duration(hours: 1));
    if (scheduledDate.isBefore(now)) {
      scheduledDate = task.deadline!;
    }

    if (scheduledDate.isBefore(now)) return false;

    try {
      const androidDetails = AndroidNotificationDetails(
        'org_task_deadline_channel',
        'Pengingat Deadline Tugas',
        channelDescription:
            'Notifikasi pengingat batas waktu pengerjaan tugas organisasi',
        importance: Importance.max,
        priority: Priority.high,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        _notificationIdForTask(task.id),
        'Pengingat Tugas: ${task.title}',
        'Kegiatan: $activityName • Prioritas: ${task.priority.label}',
        tz.TZDateTime.from(scheduledDate, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return true;
    } catch (e) {
      debugPrint('Failed to schedule notification: $e');
      return false;
    }
  }

  Future<void> cancelTaskReminder(String taskId) async {
    try {
      await _plugin.cancel(_notificationIdForTask(taskId));
    } catch (e) {
      debugPrint('Cancel notification warning: $e');
    }
  }

  Future<void> showTestNotification() async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'org_task_deadline_channel',
        'Pengingat Deadline Tugas',
        channelDescription:
            'Notifikasi pengingat batas waktu pengerjaan tugas organisasi',
        importance: Importance.max,
        priority: Priority.high,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.show(
        99999,
        'Simulasi Reminder Organisasi',
        'Notifikasi lokal berfungsi dengan baik! Tugas mendekati deadline akan tampil seperti ini.',
        details,
      );
    } catch (e) {
      debugPrint('Show test notification warning: $e');
    }
  }
}
