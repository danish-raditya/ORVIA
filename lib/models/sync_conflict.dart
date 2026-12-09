/// Catatan konflik tulis yang tersimpan di `users/{uid}/conflicts/{id}`.
class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.activityId,
    required this.localRevision,
    required this.remoteRevision,
    required this.resolvedRevision,
    required this.fields,
    required this.resolution,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String taskTitle;
  final String activityId;
  final int localRevision;
  final int remoteRevision;
  final int resolvedRevision;
  final List<String> fields;
  final String resolution;
  final DateTime createdAt;

  factory SyncConflict.fromMap(String id, Map<String, dynamic> data) {
    return SyncConflict(
      id: id,
      taskId: (data['taskId'] as String?) ?? '',
      taskTitle: (data['taskTitle'] as String?) ?? '',
      activityId: (data['activityId'] as String?) ?? '',
      localRevision: (data['localRevision'] as num?)?.toInt() ?? 0,
      remoteRevision: (data['remoteRevision'] as num?)?.toInt() ?? 0,
      resolvedRevision: (data['resolvedRevision'] as num?)?.toInt() ?? 0,
      fields:
          (data['fields'] as List?)?.whereType<String>().toList() ?? const [],
      resolution: (data['resolution'] as String?) ?? '',
      createdAt: data['createdAt'] is DateTime
          ? data['createdAt'] as DateTime
          : DateTime.tryParse('${data['createdAt']}') ?? DateTime.now(),
    );
  }
}
