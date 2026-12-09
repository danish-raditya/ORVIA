// Benchmark biaya komputasi penjadwalan dependensi dan evaluasi produktivitas.
//
// Dijalankan dengan `flutter test test/benchmark_test.dart`. Dataset yang
// dipakai adalah data sintetis yang dibangkitkan di dalam tes, bukan data
// pengguna. Angka yang dicetak dipakai pada Tabel hasil di makalah.
import 'package:flutter_test/flutter_test.dart';
import 'package:org_activity_manager/logic/productivity_evaluator.dart';
import 'package:org_activity_manager/logic/task_scheduler.dart';
import 'package:org_activity_manager/models/task.dart';

TaskItem _buildTask(int index, int total) {
  final status = index % 4 == 0
      ? TaskStatus.completed
      : index % 7 == 0
          ? TaskStatus.inProgress
          : TaskStatus.notStarted;
  final priority = switch (index % 3) {
    0 => TaskPriority.high,
    1 => TaskPriority.medium,
    _ => TaskPriority.low,
  };
  return TaskItem(
    id: 'T$index',
    activityId: 'benchmark',
    title: 'Task ${index.toString().padLeft(5, '0')}',
    status: status,
    priority: priority,
    deadline: DateTime(2026, 7, 1).add(Duration(hours: index % (total + 1))),
    completedAt: status == TaskStatus.completed
        ? DateTime(2026, 6, 20).add(Duration(hours: index % 48))
        : null,
    dependsOn: index == 0 ? const [] : <String>['T${index - 1}'],
    createdAt: DateTime(2026, 6, 1),
    updatedAt: DateTime(2026, 6, 1),
  );
}

List<TaskItem> _dataset(int n) =>
    List<TaskItem>.generate(n, (index) => _buildTask(index, n));

/// Baseline: pengurutan biasa tanpa memperhitungkan prasyarat.
void _baseline(List<TaskItem> tasks) {
  final copy = List<TaskItem>.of(tasks);
  copy.sort((a, b) {
    final da = a.deadline;
    final db = b.deadline;
    if (da != null && db != null) {
      final byDate = da.compareTo(db);
      if (byDate != 0) return byDate;
    } else if (da != null) {
      return -1;
    } else if (db != null) {
      return 1;
    }
    final byPriority = b.priority.rank.compareTo(a.priority.rank);
    if (byPriority != 0) return byPriority;
    return a.title.compareTo(b.title);
  });
  var completed = 0;
  for (final task in copy) {
    if (task.status == TaskStatus.completed) completed++;
  }
  if (completed < 0) throw StateError('unreachable');
}

/// Treatment: penjadwalan topologis + evaluasi produktivitas rule-based.
void _treatment(List<TaskItem> tasks) {
  final schedule = buildSchedule(tasks);
  final report = evaluateProductivity(tasks, now: DateTime(2026, 7, 15));
  if (schedule.ordered.length != tasks.length) {
    throw StateError('task hilang dari jadwal');
  }
  if (report.score < 0) throw StateError('skor tidak valid');
}

({double mean, double max}) _measure(
  void Function(List<TaskItem>) operation,
  List<TaskItem> data, {
  int iterations = 15,
}) {
  for (var i = 0; i < 3; i++) {
    operation(data);
  }
  final samples = <double>[];
  for (var i = 0; i < iterations; i++) {
    final watch = Stopwatch()..start();
    operation(data);
    watch.stop();
    samples.add(watch.elapsedMicroseconds / 1000);
  }
  final mean = samples.reduce((a, b) => a + b) / samples.length;
  final max = samples.reduce((a, b) => a > b ? a : b);
  return (mean: mean, max: max);
}

void main() {
  test('Benchmark penjadwalan dan evaluasi produktivitas', () {
    const sizes = [100, 500, 1000, 2000];
    // ignore: avoid_print
    print('N,baseline_mean_ms,treatment_mean_ms,treatment_max_ms');
    for (final n in sizes) {
      final data = _dataset(n);
      final baseline = _measure(_baseline, data);
      final treatment = _measure(_treatment, data);
      // ignore: avoid_print
      print('$n,${baseline.mean.toStringAsFixed(3)},'
          '${treatment.mean.toStringAsFixed(3)},'
          '${treatment.max.toStringAsFixed(3)}');
      expect(treatment.mean, lessThan(2000),
          reason: 'Penjadwalan $n task harus selesai di bawah 2 detik');
    }
  });
}
