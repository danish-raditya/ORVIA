import '../models/task.dart';
import 'task_scheduler.dart';

/// Satu butir aturan evaluasi produktivitas beserta bobot dan capaiannya.
class ProductivityRuleResult {
  const ProductivityRuleResult({
    required this.code,
    required this.label,
    required this.detail,
    required this.earned,
    required this.maxPoints,
  });

  final String code;
  final String label;
  final String detail;
  final double earned;
  final double maxPoints;

  double get ratio => maxPoints == 0 ? 0 : earned / maxPoints;
}

/// Laporan produktivitas rule-based untuk satu kegiatan.
class ProductivityReport {
  const ProductivityReport({
    required this.score,
    required this.label,
    required this.rules,
    required this.totalTasks,
    required this.completedTasks,
    required this.overdueTasks,
    required this.blockedTasks,
    required this.hasDependencyCycle,
  });

  final double score;
  final String label;
  final List<ProductivityRuleResult> rules;
  final int totalTasks;
  final int completedTasks;
  final int overdueTasks;
  final int blockedTasks;
  final bool hasDependencyCycle;

  double get completionRatio =>
      totalTasks == 0 ? 0 : completedTasks / totalTasks;
}

/// Aturan dan bobot tetap (total 100 poin).
///
/// R1 30% penyelesaian, R2 25% ketepatan waktu, R3 20% prioritas tinggi,
/// R4 15% penalti keterlambatan, R5 10% kesiapan dependensi.
const double kWeightCompletion = 30;
const double kWeightOnTime = 25;
const double kWeightHighPriority = 20;
const double kWeightOverdue = 15;
const double kWeightDependencies = 10;

ProductivityReport evaluateProductivity(
  List<TaskItem> tasks, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final schedule = buildSchedule(tasks);

  final total = tasks.length;
  final completedList =
      tasks.where((task) => task.status == TaskStatus.completed).toList();
  final openTasks =
      tasks.where((task) => task.status != TaskStatus.completed).toList();
  final completed = completedList.length;

  // R1 — rasio penyelesaian.
  final r1 = total == 0
      ? kWeightCompletion
      : kWeightCompletion * (completed / total);

  // R2 — ketepatan waktu task selesai yang memiliki deadline.
  final completedWithDeadline = completedList
      .where((task) => task.deadline != null)
      .toList(growable: false);
  final onTime = completedWithDeadline.where((task) {
    final finishedAt = task.completedAt ?? task.updatedAt;
    return !finishedAt.isAfter(task.deadline!);
  }).length;
  final r2 = completedWithDeadline.isEmpty
      ? kWeightOnTime
      : kWeightOnTime * (onTime / completedWithDeadline.length);

  // R3 — penyelesaian task prioritas tinggi.
  final highPriority =
      tasks.where((task) => task.priority == TaskPriority.high).toList();
  final highPriorityCompleted = highPriority
      .where((task) => task.status == TaskStatus.completed)
      .length;
  final r3 = highPriority.isEmpty
      ? kWeightHighPriority
      : kWeightHighPriority * (highPriorityCompleted / highPriority.length);

  // R4 — penalti task terbuka yang melewati deadline.
  final overdue = openTasks
      .where((task) =>
          task.deadline != null && task.deadline!.isBefore(reference))
      .toList(growable: false);
  final r4 = openTasks.isEmpty
      ? kWeightOverdue
      : kWeightOverdue * (1 - overdue.length / openTasks.length);

  // R5 — kesiapan dependensi; siklus membuat skor komponen ini nol.
  final blocked =
      openTasks.where((task) => schedule.isBlocked(task.id)).toList();
  final r5 = schedule.hasCycle
      ? 0.0
      : openTasks.isEmpty
          ? kWeightDependencies
          : kWeightDependencies * (1 - blocked.length / openTasks.length);

  final rawScore = r1 + r2 + r3 + r4 + r5;
  final score = double.parse(rawScore.toStringAsFixed(1));

  final rules = <ProductivityRuleResult>[
    ProductivityRuleResult(
      code: 'R1',
      label: 'Penyelesaian task',
      detail: total == 0
          ? 'Belum ada task; komponen dinilai netral.'
          : '$completed dari $total task selesai '
              '(${(completed / total * 100).toStringAsFixed(0)}%).',
      earned: _round(r1),
      maxPoints: kWeightCompletion,
    ),
    ProductivityRuleResult(
      code: 'R2',
      label: 'Ketepatan waktu',
      detail: completedWithDeadline.isEmpty
          ? 'Belum ada task selesai berdeadline; komponen dinilai netral.'
          : '$onTime dari ${completedWithDeadline.length} task selesai '
              'tepat waktu.',
      earned: _round(r2),
      maxPoints: kWeightOnTime,
    ),
    ProductivityRuleResult(
      code: 'R3',
      label: 'Prioritas tinggi',
      detail: highPriority.isEmpty
          ? 'Tidak ada task prioritas tinggi; komponen dinilai netral.'
          : '$highPriorityCompleted dari ${highPriority.length} task prioritas '
              'tinggi selesai.',
      earned: _round(r3),
      maxPoints: kWeightHighPriority,
    ),
    ProductivityRuleResult(
      code: 'R4',
      label: 'Keterlambatan',
      detail: openTasks.isEmpty
          ? 'Tidak ada task terbuka; tidak ada penalti.'
          : '${overdue.length} dari ${openTasks.length} task terbuka '
              'melewati deadline.',
      earned: _round(r4),
      maxPoints: kWeightOverdue,
    ),
    ProductivityRuleResult(
      code: 'R5',
      label: 'Kesiapan dependensi',
      detail: schedule.hasCycle
          ? 'Terdeteksi siklus dependensi; komponen dinilai nol.'
          : openTasks.isEmpty
              ? 'Tidak ada task terbuka; tidak ada task terhambat.'
              : '${blocked.length} dari ${openTasks.length} task terbuka '
                  'menunggu prasyarat.',
      earned: _round(r5),
      maxPoints: kWeightDependencies,
    ),
  ];

  return ProductivityReport(
    score: score,
    label: productivityLabel(score),
    rules: rules,
    totalTasks: total,
    completedTasks: completed,
    overdueTasks: overdue.length,
    blockedTasks: blocked.length,
    hasDependencyCycle: schedule.hasCycle,
  );
}

String productivityLabel(double score) {
  if (score >= 85) return 'Sangat Produktif';
  if (score >= 70) return 'Produktif';
  if (score >= 55) return 'Cukup Produktif';
  return 'Perlu Perbaikan';
}

double _round(double value) => double.parse(value.toStringAsFixed(1));
