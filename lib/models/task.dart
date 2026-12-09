enum TaskStatus { notStarted, inProgress, completed }

enum TaskPriority { low, medium, high }

extension TaskStatusExtension on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.notStarted:
        return 'Belum Dimulai';
      case TaskStatus.inProgress:
        return 'Sedang Dikerjakan';
      case TaskStatus.completed:
        return 'Selesai';
    }
  }

  /// Peringkat kemajuan, dipakai oleh resolusi konflik agar status yang lebih
  /// maju tidak kalah oleh tulisan yang lebih lama.
  int get progressRank {
    switch (this) {
      case TaskStatus.notStarted:
        return 0;
      case TaskStatus.inProgress:
        return 1;
      case TaskStatus.completed:
        return 2;
    }
  }
}

extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Rendah';
      case TaskPriority.medium:
        return 'Sedang';
      case TaskPriority.high:
        return 'Tinggi';
    }
  }

  int get rank {
    switch (this) {
      case TaskPriority.low:
        return 0;
      case TaskPriority.medium:
        return 1;
      case TaskPriority.high:
        return 2;
    }
  }
}

class TaskItem {
  final String id;
  final String activityId;
  final String title;
  final String note;
  final String? assignee;
  final DateTime? deadline;
  final TaskPriority priority;
  final TaskStatus status;

  /// ID task lain pada kegiatan yang sama yang harus selesai lebih dulu.
  final List<String> dependsOn;

  /// Nomor revisi dokumen Firestore. Dipakai untuk deteksi konflik tulis
  /// (optimistic concurrency), bukan penghitung lokal.
  final int revision;

  /// Waktu task benar-benar ditandai selesai; null bila belum selesai.
  final DateTime? completedAt;

  final DateTime createdAt;
  final DateTime updatedAt;

  const TaskItem({
    required this.id,
    required this.activityId,
    required this.title,
    this.note = '',
    this.assignee,
    this.deadline,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.notStarted,
    this.dependsOn = const [],
    this.revision = 1,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  TaskItem copyWith({
    String? id,
    String? activityId,
    String? title,
    String? note,
    String? assignee,
    bool clearAssignee = false,
    DateTime? deadline,
    bool clearDeadline = false,
    TaskPriority? priority,
    TaskStatus? status,
    List<String>? dependsOn,
    int? revision,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TaskItem(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      title: title ?? this.title,
      note: note ?? this.note,
      assignee: clearAssignee ? null : (assignee ?? this.assignee),
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      priority: priority ?? this.priority,
      status: status ?? this.status,
      dependsOn: dependsOn ?? this.dependsOn,
      revision: revision ?? this.revision,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'activityId': activityId,
        'title': title,
        'note': note,
        'assignee': assignee,
        'deadline': deadline?.toIso8601String(),
        'priority': priority.name,
        'status': status.name,
        'dependsOn': dependsOn,
        'revision': revision,
        'completedAt': completedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        activityId: json['activityId'] as String,
        title: json['title'] as String,
        note: (json['note'] as String?) ?? '',
        assignee: json['assignee'] as String?,
        deadline: json['deadline'] != null
            ? DateTime.parse(json['deadline'] as String)
            : null,
        priority: TaskPriority.values.firstWhere(
          (e) => e.name == json['priority'],
          orElse: () => TaskPriority.medium,
        ),
        status: TaskStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => TaskStatus.notStarted,
        ),
        dependsOn: (json['dependsOn'] as List?)
                ?.whereType<String>()
                .toList(growable: false) ??
            const [],
        revision: (json['revision'] as num?)?.toInt() ?? 1,
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'] as String)
            : null,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}

double calculateProgress(List<TaskItem> tasks) {
  if (tasks.isEmpty) return 0.0;
  final completed =
      tasks.where((task) => task.status == TaskStatus.completed).length;
  return completed / tasks.length;
}
