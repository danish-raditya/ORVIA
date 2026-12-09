import '../models/task.dart';
import 'task_scheduler.dart';

/// Hasil penggabungan dua versi task yang bertabrakan.
class ConflictResolution {
  const ConflictResolution({
    required this.merged,
    required this.conflictingFields,
    required this.notes,
  });

  final TaskItem merged;
  final List<String> conflictingFields;

  /// Penjelasan aturan yang dipakai, disimpan ke log konflik.
  final List<String> notes;

  String get summary => notes.join(' ');
}

/// Resolusi konflik deterministik untuk penulisan Firestore yang bersamaan.
///
/// Aturan yang dipakai:
/// - status: peringkat kemajuan tertinggi menang (completed > inProgress >
///   notStarted);
/// - deadline: deadline paling awal menang (konservatif);
/// - priority: prioritas tertinggi menang;
/// - dependsOn: gabungan prasyarat, dibuang bila membentuk siklus;
/// - title/note/assignee: versi server (remote) dipertahankan;
/// - completedAt: dipertahankan bila hasil akhir selesai.
ConflictResolution resolveTaskConflict({
  required TaskItem local,
  required TaskItem remote,
  List<TaskItem> allTasks = const [],
}) {
  final fields = <String>[];
  final notes = <String>[];

  if (local.title != remote.title) {
    fields.add('title');
  }
  if (local.note != remote.note) fields.add('note');
  if (local.assignee != remote.assignee) fields.add('assignee');
  if (local.status != remote.status) fields.add('status');
  if (local.priority != remote.priority) fields.add('priority');
  if (!_sameDate(local.deadline, remote.deadline)) fields.add('deadline');
  if (!_sameSet(local.dependsOn, remote.dependsOn)) fields.add('dependsOn');

  final status = remote.status.progressRank >= local.status.progressRank
      ? remote.status
      : local.status;
  if (local.status != remote.status) {
    notes.add('Status memakai peringkat kemajuan tertinggi '
        '(${status.name}).');
  }

  final priority = remote.priority.rank >= local.priority.rank
      ? remote.priority
      : local.priority;
  if (local.priority != remote.priority) {
    notes.add('Prioritas memakai nilai tertinggi (${priority.name}).');
  }

  final deadline = _earliestDate(local.deadline, remote.deadline);
  if (!_sameDate(local.deadline, remote.deadline)) {
    notes.add('Deadline memakai tanggal paling awal.');
  }

  var dependsOn = <String>{...remote.dependsOn, ...local.dependsOn}
    ..remove(local.id);

  if (allTasks.isNotEmpty) {
    final others = allTasks.where((task) => task.id != local.id).toList();
    if (wouldCreateCycle(others, local.id, dependsOn)) {
      dependsOn = <String>{...remote.dependsOn}..remove(local.id);
      notes.add('Gabungan prasyarat membentuk siklus; prasyarat versi server '
          'dipertahankan.');
    }
  }

  final completedAt = status == TaskStatus.completed
      ? (remote.completedAt ?? local.completedAt)
      : null;

  if (local.title != remote.title ||
      local.note != remote.note ||
      local.assignee != remote.assignee) {
    notes.add('Judul, catatan, dan penanggung jawab memakai versi server.');
  }

  return ConflictResolution(
    merged: remote.copyWith(
      status: status,
      priority: priority,
      deadline: deadline,
      clearDeadline: deadline == null,
      dependsOn: dependsOn.toList()..sort(),
      completedAt: completedAt,
      clearCompletedAt: completedAt == null,
    ),
    conflictingFields: fields,
    notes: notes,
  );
}

DateTime? _earliestDate(DateTime? a, DateTime? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.isBefore(b) ? a : b;
}

bool _sameDate(DateTime? a, DateTime? b) {
  if (a == null && b == null) return true;
  if (a == null || b == null) return false;
  return a.isAtSameMomentAs(b);
}

bool _sameSet(List<String> a, List<String> b) {
  final setA = a.toSet();
  final setB = b.toSet();
  return setA.length == setB.length && setA.containsAll(setB);
}
