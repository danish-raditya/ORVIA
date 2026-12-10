import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskPriority {
  low,
  medium,
  high;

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
}

enum TaskStatus {
  todo,
  inProgress,
  completed;

  String get label {
    switch (this) {
      case TaskStatus.todo:
        return 'Belum Dikerjakan';
      case TaskStatus.inProgress:
        return 'Sedang Dikerjakan';
      case TaskStatus.completed:
        return 'Selesai';
    }
  }
}

class OrganizationTask {
  final String id;
  final String title;
  final String description;
  final String assigneeId;
  final String? divisionId;
  final String createdBy;

  final TaskPriority priority;
  final TaskStatus status;

  final DateTime? deadline;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  const OrganizationTask({
    required this.id,
    required this.title,
    required this.description,
    required this.assigneeId,
    required this.createdBy,
    required this.priority,
    required this.status,
    this.divisionId,
    this.deadline,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  factory OrganizationTask.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Tugas tidak ditemukan.');
    }

    return OrganizationTask(
      id: document.id,
      title: data['title'] as String,
      description: data['description'] as String,
      assigneeId: data['assigneeId'] as String,
      divisionId: data['divisionId'] as String?,
      createdBy: data['createdBy'] as String,
      priority: TaskPriority.values.byName(
        data['priority'] as String,
      ),
      status: TaskStatus.values.byName(
        data['status'] as String,
      ),
      deadline: (data['deadline'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  bool get isCompleted => status == TaskStatus.completed;

  bool get isOverdue =>
      !isCompleted && deadline != null && DateTime.now().isAfter(deadline!);

  bool get isHighPriority => priority == TaskPriority.high;

  Map<String, dynamic> toCreateMap() {
    final dueDate = deadline;

    return {
      'title': title,
      'description': description,
      'assigneeId': assigneeId,
      'divisionId': divisionId,
      'createdBy': createdBy,
      'priority': priority.name,
      'status': status.name,
      'deadline': dueDate == null ? null : Timestamp.fromDate(dueDate),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'completedAt': null,
    };
  }
}
