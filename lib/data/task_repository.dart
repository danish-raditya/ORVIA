import 'package:flutter/foundation.dart';

import '../models/task.dart';
import 'data_sources.dart';
import 'local_storage_service.dart';

class TaskRepository implements TaskSource {
  final LocalStorageService _storage;

  final ValueNotifier<List<TaskItem>> _tasksNotifier =
      ValueNotifier<List<TaskItem>>([]);

  TaskRepository(this._storage) {
    _syncNotifier();
  }

  @override
  ValueNotifier<List<TaskItem>> get tasksNotifier => _tasksNotifier;

  @override
  List<TaskItem> getAllTasks() => _storage.getTasks();

  @override
  List<TaskItem> getTasksByActivity(String activityId) {
    return _storage
        .getTasks()
        .where((task) => task.activityId == activityId)
        .toList();
  }

  @override
  Future<void> saveTask(TaskItem task) async {
    final tasks = _storage.getTasks();
    final index = tasks.indexWhere((t) => t.id == task.id);
    if (index >= 0) {
      tasks[index] = task;
    } else {
      tasks.add(task);
    }
    await _storage.saveTasks(tasks);
    _syncNotifier();
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final tasks = _storage.getTasks()..removeWhere((t) => t.id == taskId);
    await _storage.saveTasks(tasks);
    _syncNotifier();
  }

  @override
  Future<List<TaskItem>> deleteTasksByActivity(String activityId) async {
    final allTasks = _storage.getTasks();
    final removedTasks =
        allTasks.where((t) => t.activityId == activityId).toList();
    allTasks.removeWhere((t) => t.activityId == activityId);
    await _storage.saveTasks(allTasks);
    _syncNotifier();
    return removedTasks;
  }

  void _syncNotifier() {
    _tasksNotifier.value = getAllTasks();
  }
}
