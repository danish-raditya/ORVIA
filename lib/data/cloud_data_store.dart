import 'dart:async';

import 'package:flutter/foundation.dart';

import '../cloud/firebase_cloud_service.dart';
import '../models/activity.dart';
import '../models/sync_conflict.dart';
import '../models/task.dart';
import 'data_sources.dart';
import 'local_storage_service.dart';

/// Jembatan Firestore -> UI.
///
/// Memakai `snapshots()` dari [FirebaseCloudService] dan meneruskan hasilnya
/// ke [ValueNotifier], sehingga seluruh halaman bisa rebuild real-time tanpa
/// perlu memanggil `_refreshData()` manual setelah CRUD.
class CloudDataStore implements ActivitySource, TaskSource {
  CloudDataStore(this.cloud) {
    _activitySubscription = cloud.watchKegiatan().listen((activities) {
      _activitiesNotifier.value = activities;
    });
    _taskSubscription = cloud.watchTasks().listen((tasks) {
      _tasksNotifier.value = tasks;
    });
    _conflictSubscription = cloud.watchConflicts().listen((conflicts) {
      _conflictsNotifier.value = conflicts;
    });
  }

  final FirebaseCloudService cloud;

  final ValueNotifier<List<Activity>> _activitiesNotifier =
      ValueNotifier<List<Activity>>([]);
  final ValueNotifier<List<TaskItem>> _tasksNotifier =
      ValueNotifier<List<TaskItem>>([]);
  final ValueNotifier<List<SyncConflict>> _conflictsNotifier =
      ValueNotifier<List<SyncConflict>>([]);

  StreamSubscription<List<Activity>>? _activitySubscription;
  StreamSubscription<List<TaskItem>>? _taskSubscription;
  StreamSubscription<List<SyncConflict>>? _conflictSubscription;

  @override
  ValueNotifier<List<Activity>> get activitiesNotifier => _activitiesNotifier;

  @override
  ValueNotifier<List<TaskItem>> get tasksNotifier => _tasksNotifier;

  ValueNotifier<List<SyncConflict>> get conflictsNotifier => _conflictsNotifier;

  @override
  List<Activity> getAllActivities() => _activitiesNotifier.value;

  @override
  List<TaskItem> getAllTasks() => _tasksNotifier.value;

  @override
  List<TaskItem> getTasksByActivity(String activityId) {
    return _tasksNotifier.value
        .where((task) => task.activityId == activityId)
        .toList();
  }

  @override
  Future<void> saveActivity(Activity activity) => cloud.saveKegiatan(activity);

  @override
  Future<void> deleteActivity(String id) => cloud.deleteKegiatan(id);

  @override
  Future<void> saveTask(TaskItem task) =>
      cloud.saveTask(task, allTasks: getAllTasks());

  @override
  Future<void> deleteTask(String taskId) => cloud.deleteTask(taskId);

  @override
  Future<List<TaskItem>> deleteTasksByActivity(String activityId) =>
      cloud.deleteTasksByActivity(activityId);

  /// Menyalin data lokal ke Firestore hanya saat collection masih kosong.
  /// Dipakai sekali saat startup supaya app tidak tampak kosong pada install
  /// pertama, tanpa menimpa data cloud yang sudah ada.
  Future<void> seedFromLocalIfEmpty(LocalStorageService storage) async {
    final hasActivities = await cloud.hasAnyKegiatan();
    final hasTasks = await cloud.hasAnyTask();

    if (!hasActivities) {
      for (final activity in storage.getActivities()) {
        await cloud.saveKegiatan(activity);
      }
    }

    if (!hasTasks) {
      for (final task in storage.getTasks()) {
        await cloud.saveTask(task);
      }
    }
  }

  Future<void> dispose() async {
    await _activitySubscription?.cancel();
    await _taskSubscription?.cancel();
    await _conflictSubscription?.cancel();
    _activitiesNotifier.dispose();
    _tasksNotifier.dispose();
    _conflictsNotifier.dispose();
  }
}
