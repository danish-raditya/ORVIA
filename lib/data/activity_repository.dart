import 'package:flutter/foundation.dart';

import '../models/activity.dart';
import 'data_sources.dart';
import 'local_storage_service.dart';

class ActivityRepository implements ActivitySource {
  final LocalStorageService _storage;

  final ValueNotifier<List<Activity>> _activitiesNotifier =
      ValueNotifier<List<Activity>>([]);

  ActivityRepository(this._storage) {
    _syncNotifier();
  }

  @override
  ValueNotifier<List<Activity>> get activitiesNotifier => _activitiesNotifier;

  @override
  List<Activity> getAllActivities() {
    final list = _storage.getActivities();
    list.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    return list;
  }

  Activity? getById(String id) {
    try {
      return _storage.getActivities().firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveActivity(Activity activity) async {
    final activities = _storage.getActivities();
    final index = activities.indexWhere((a) => a.id == activity.id);
    if (index >= 0) {
      activities[index] = activity;
    } else {
      activities.add(activity);
    }
    await _storage.saveActivities(activities);
    _syncNotifier();
  }

  @override
  Future<void> deleteActivity(String id) async {
    final activities = _storage.getActivities()..removeWhere((a) => a.id == id);
    await _storage.saveActivities(activities);
    _syncNotifier();
  }

  void _syncNotifier() {
    _activitiesNotifier.value = getAllActivities();
  }
}
