import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity.dart';
import '../models/task.dart';

class LocalStorageService {
  static const String _activitiesKey = 'org_activities_data';
  static const String _tasksKey = 'org_tasks_data';
  static const String _reminderPrefKey = 'org_reminder_enabled';
  static const String _seededKey = 'org_initial_seeded';

  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  static Future<LocalStorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    final service = LocalStorageService(prefs);
    await service._seedInitialDataIfNeeded();
    return service;
  }

  List<Activity> getActivities() {
    final raw = _prefs.getString(_activitiesKey);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(raw);
    return decoded
        .map((item) => Activity.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveActivities(List<Activity> activities) async {
    final encoded = jsonEncode(activities.map((a) => a.toJson()).toList());
    await _prefs.setString(_activitiesKey, encoded);
  }

  List<TaskItem> getTasks() {
    final raw = _prefs.getString(_tasksKey);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(raw);
    return decoded
        .map((item) => TaskItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTasks(List<TaskItem> tasks) async {
    final encoded = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await _prefs.setString(_tasksKey, encoded);
  }

  bool isReminderEnabled() => _prefs.getBool(_reminderPrefKey) ?? true;

  Future<void> setReminderEnabled(bool value) async {
    await _prefs.setBool(_reminderPrefKey, value);
  }

  Future<void> _seedInitialDataIfNeeded() async {
    final isSeeded = _prefs.getBool(_seededKey) ?? false;
    if (!isSeeded) {
      await loadDemoData();
      await _prefs.setBool(_seededKey, true);
    }
  }

  Future<void> loadDemoData() async {
    final now = DateTime.now();
    final demoActivities = [
      Activity(
        id: 'act-1',
        name: 'Seminar Nasional TechFest HMIF',
        description:
            'Seminar tahunan teknologi informasi dan AI untuk mahasiswa se-Malang Raya.',
        eventDate: now.add(const Duration(days: 14)),
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      Activity(
        id: 'act-2',
        name: 'Malam Keakraban & Upgrading Pengurus',
        description:
            'Kegiatan internal penguatan kapasitas dan solidaritas pengurus himpunan.',
        eventDate: now.add(const Duration(days: 25)),
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];

    final demoTasks = [
      TaskItem(
        id: 'tsk-101',
        activityId: 'act-1',
        title: 'Menyusun proposal & RAB kegiatan',
        note: 'Koordinasi dengan sekretaris dan bendahara umum.',
        assignee: 'Ahmad Danish',
        deadline: now.add(const Duration(days: 1, hours: 3)),
        priority: TaskPriority.high,
        status: TaskStatus.completed,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      TaskItem(
        id: 'tsk-102',
        activityId: 'act-1',
        title: 'Mengurus surat peminjaman Auditorium',
        note: 'Pastikan surat sudah ditandatangani Ketua Jurusan.',
        assignee: 'Ahmad Naqib',
        deadline: now.add(const Duration(days: 2, hours: 5)),
        priority: TaskPriority.high,
        status: TaskStatus.completed,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      TaskItem(
        id: 'tsk-103',
        activityId: 'act-1',
        title: 'Membuat desain poster & feed publikasi IG',
        note: 'Siapkan ukuran 4:5 untuk feed dan 9:16 untuk story.',
        assignee: 'Faizul Huda',
        deadline: now.add(const Duration(days: 1, hours: 6)),
        priority: TaskPriority.medium,
        status: TaskStatus.inProgress,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
      ),
      TaskItem(
        id: 'tsk-104',
        activityId: 'act-1',
        title: 'Menghubungi narasumber utama & moderator',
        note: 'Kirimkan TOR acara dan konfirmasi ketersediaan waktu.',
        assignee: 'Divisi Acara',
        deadline: now.add(const Duration(days: 3)),
        priority: TaskPriority.high,
        status: TaskStatus.notStarted,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
      ),
      TaskItem(
        id: 'tsk-105',
        activityId: 'act-1',
        title: 'Pemesanan konsumsi peserta & VIP',
        note: 'Survei 3 vendor katering sekitar kampus.',
        assignee: 'Divisi Konsumsi',
        deadline: now.add(const Duration(days: 6)),
        priority: TaskPriority.low,
        status: TaskStatus.notStarted,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now,
      ),
    ];

    await saveActivities(demoActivities);
    await saveTasks(demoTasks);
  }

  Future<void> clearAllData() async {
    await saveActivities([]);
    await saveTasks([]);
  }
}
