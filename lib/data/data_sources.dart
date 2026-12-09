import 'package:flutter/foundation.dart';

import '../models/activity.dart';
import '../models/task.dart';

/// Kontrak data kegiatan yang dipakai UI.
/// Implementasi lokal: [ActivityRepository].
/// Implementasi cloud: [CloudDataStore] (Cloud Firestore + snapshots()).
abstract class ActivitySource {
  ValueNotifier<List<Activity>> get activitiesNotifier;

  List<Activity> getAllActivities();

  Future<void> saveActivity(Activity activity);

  Future<void> deleteActivity(String id);
}

/// Kontrak data tugas yang dipakai UI.
/// Implementasi lokal: [TaskRepository].
/// Implementasi cloud: [CloudDataStore] (Cloud Firestore + snapshots()).
abstract class TaskSource {
  ValueNotifier<List<TaskItem>> get tasksNotifier;

  List<TaskItem> getAllTasks();

  List<TaskItem> getTasksByActivity(String activityId);

  Future<void> saveTask(TaskItem task);

  Future<void> deleteTask(String taskId);

  Future<List<TaskItem>> deleteTasksByActivity(String activityId);
}
