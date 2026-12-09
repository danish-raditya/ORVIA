import 'package:flutter_test/flutter_test.dart';
import 'package:org_activity_manager/logic/conflict_resolver.dart';
import 'package:org_activity_manager/logic/productivity_evaluator.dart';
import 'package:org_activity_manager/logic/task_scheduler.dart';
import 'package:org_activity_manager/models/task.dart';

/// Dataset uji tetap (fixture) untuk evaluasi produktivitas.
///
/// Sengaja memakai tanggal absolut agar hasil uji dapat direproduksi dan
/// dilaporkan di makalah. Bukan data pengguna sebenarnya.
TaskItem _task({
  required String id,
  required String title,
  TaskStatus status = TaskStatus.notStarted,
  TaskPriority priority = TaskPriority.medium,
  DateTime? deadline,
  DateTime? completedAt,
  List<String> dependsOn = const [],
}) {
  final created = DateTime(2026, 6, 1, 8);
  return TaskItem(
    id: id,
    activityId: 'kegiatan-uji',
    title: title,
    status: status,
    priority: priority,
    deadline: deadline,
    completedAt: completedAt,
    dependsOn: dependsOn,
    createdAt: created,
    updatedAt: completedAt ?? created,
  );
}

List<TaskItem> _fixture() => [
      _task(
        id: 'A',
        title: 'Rapat koordinasi awal',
        status: TaskStatus.completed,
        priority: TaskPriority.high,
        deadline: DateTime(2026, 6, 10, 12),
        completedAt: DateTime(2026, 6, 9, 9),
      ),
      _task(
        id: 'B',
        title: 'Susun proposal sponsor',
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        deadline: DateTime(2026, 6, 12, 12),
        dependsOn: const ['A'],
      ),
      _task(
        id: 'C',
        title: 'Cetak materi publikasi',
        deadline: DateTime(2026, 6, 20, 12),
        dependsOn: const ['B'],
      ),
      _task(
        id: 'D',
        title: 'Rekap dokumentasi',
        status: TaskStatus.completed,
        priority: TaskPriority.low,
        deadline: DateTime(2026, 6, 18, 12),
        completedAt: DateTime(2026, 6, 19, 9),
      ),
      _task(id: 'E', title: 'Evaluasi internal'),
    ];

void main() {
  group('Penjadwalan dependensi', () {
    test('Urutan topologis menempatkan prasyarat sebelum task berikutnya', () {
      final schedule = buildSchedule(_fixture());
      final order = schedule.ordered.map((task) => task.id).toList();

      expect(order.indexOf('A'), lessThan(order.indexOf('B')));
      expect(order.indexOf('B'), lessThan(order.indexOf('C')));
      expect(schedule.hasCycle, isFalse);
      expect(schedule.missingDependencyIds, isEmpty);
    });

    test('Task dengan prasyarat belum selesai ditandai terhambat', () {
      final schedule = buildSchedule(_fixture());

      expect(schedule.isBlocked('B'), isFalse); // A sudah selesai
      expect(schedule.blockersOf('C'), equals(['B']));
      expect(schedule.isBlocked('E'), isFalse);
    });

    test('Siklus dependensi terdeteksi dan tidak menghilangkan task', () {
      final tasks = [
        _task(id: 'X', title: 'X', dependsOn: const ['Y']),
        _task(id: 'Y', title: 'Y', dependsOn: const ['X']),
        _task(id: 'Z', title: 'Z'),
      ];
      final schedule = buildSchedule(tasks);

      expect(schedule.hasCycle, isTrue);
      expect(schedule.cycleTaskIds, containsAll(<String>['X', 'Y']));
      expect(schedule.ordered.length, 3);
    });

    test('wouldCreateCycle mencegah prasyarat melingkar', () {
      final tasks = [
        _task(id: 'A', title: 'A'),
        _task(id: 'B', title: 'B', dependsOn: const ['A']),
        _task(id: 'C', title: 'C', dependsOn: const ['B']),
      ];

      expect(
        wouldCreateCycle(tasks, 'A', const ['C']),
        isTrue,
        reason: 'A -> C -> B -> A membentuk siklus',
      );
      expect(wouldCreateCycle(tasks, 'A', const ['B']), isTrue);
      expect(wouldCreateCycle(tasks, 'D', const ['C']), isFalse);
    });
  });

  group('Evaluasi produktivitas rule-based', () {
    test('Fixture 5 task menghasilkan skor dan rincian yang dapat dihitung', () {
      final report = evaluateProductivity(
        _fixture(),
        now: DateTime(2026, 6, 15, 12),
      );

      expect(report.totalTasks, 5);
      expect(report.completedTasks, 2);
      expect(report.overdueTasks, 1);
      expect(report.blockedTasks, 1);
      expect(report.score, 51.2);
      expect(report.label, 'Perlu Perbaikan');
      expect(report.rules.length, 5);
      expect(
        report.rules.map((rule) => rule.earned).reduce((a, b) => a + b),
        closeTo(report.score, 0.11),
      );
    });

    test('Kegiatan tanpa task dinilai netral, bukan nol', () {
      final report = evaluateProductivity([], now: DateTime(2026, 6, 15));
      expect(report.score, 100);
      expect(report.label, 'Sangat Produktif');
    });

    test('Siklus dependensi menghapus komponen kesiapan dependensi', () {
      final tasks = [
        _task(
          id: 'X',
          title: 'X',
          priority: TaskPriority.high,
          status: TaskStatus.completed,
          dependsOn: const ['Y'],
        ),
        _task(id: 'Y', title: 'Y', dependsOn: const ['X']),
      ];
      final report =
          evaluateProductivity(tasks, now: DateTime(2026, 6, 15));

      expect(report.hasDependencyCycle, isTrue);
      final r5 = report.rules.firstWhere((rule) => rule.code == 'R5');
      expect(r5.earned, 0);
      expect(report.score, lessThan(100));
    });

    test('Label mengikuti ambang batas yang terdokumentasi', () {
      expect(productivityLabel(100), 'Sangat Produktif');
      expect(productivityLabel(85), 'Sangat Produktif');
      expect(productivityLabel(84.9), 'Produktif');
      expect(productivityLabel(70), 'Produktif');
      expect(productivityLabel(69.9), 'Cukup Produktif');
      expect(productivityLabel(55), 'Cukup Produktif');
      expect(productivityLabel(54.9), 'Perlu Perbaikan');
    });
  });

  group('Resolusi konflik tulis', () {
    test('Status maju, deadline terawal, dan prasyarat gabungan menang', () {
      final local = _task(
        id: 'T1',
        title: 'Versi lokal',
        status: TaskStatus.completed,
        priority: TaskPriority.medium,
        deadline: DateTime(2026, 6, 25),
        completedAt: DateTime(2026, 6, 24),
        dependsOn: const ['A'],
      );
      final remote = _task(
        id: 'T1',
        title: 'Versi server',
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        deadline: DateTime(2026, 6, 20),
        dependsOn: const ['B'],
      );

      final resolution = resolveTaskConflict(local: local, remote: remote);

      expect(resolution.merged.title, 'Versi server');
      expect(resolution.merged.status, TaskStatus.completed);
      expect(resolution.merged.priority, TaskPriority.high);
      expect(resolution.merged.deadline, DateTime(2026, 6, 20));
      expect(resolution.merged.dependsOn, equals(['A', 'B']));
      expect(resolution.merged.completedAt, DateTime(2026, 6, 24));
      expect(
        resolution.conflictingFields,
        containsAll(<String>[
          'title',
          'status',
          'priority',
          'deadline',
          'dependsOn',
        ]),
      );
    });

    test('Gabungan prasyarat yang membentuk siklus dibatalkan', () {
      final local = _task(
        id: 'A',
        title: 'A',
        dependsOn: const ['C'],
      );
      final remote = _task(
        id: 'A',
        title: 'A',
        dependsOn: const [],
      );
      final all = [
        remote,
        _task(id: 'B', title: 'B', dependsOn: const ['A']),
        _task(id: 'C', title: 'C', dependsOn: const ['B']),
      ];

      final resolution = resolveTaskConflict(
        local: local,
        remote: remote,
        allTasks: all,
      );

      expect(resolution.merged.dependsOn, isEmpty);
      expect(resolution.summary, contains('siklus'));
    });

    test('Status yang tidak selesai menghapus completedAt', () {
      final local = _task(
        id: 'T2',
        title: 'T2',
        status: TaskStatus.notStarted,
      );
      final resolution = resolveTaskConflict(
        local: local,
        remote: _task(
          id: 'T2',
          title: 'T2',
          status: TaskStatus.inProgress,
        ),
      );

      expect(resolution.merged.status, TaskStatus.inProgress);
      expect(resolution.merged.completedAt, isNull);
    });
  });

  group('Serialisasi model task', () {
    test('dependsOn, revision, dan completedAt bertahan setelah toJson/fromJson',
        () {
      final original = _task(
        id: 'S1',
        title: 'Task serialisasi',
        status: TaskStatus.completed,
        dependsOn: const ['A', 'B'],
        completedAt: DateTime(2026, 6, 7, 10),
      ).copyWith(revision: 4);

      final restored = TaskItem.fromJson(original.toJson());

      expect(restored.dependsOn, equals(['A', 'B']));
      expect(restored.revision, 4);
      expect(restored.completedAt, original.completedAt);
    });

    test('Data lama tanpa field baru tetap dapat dibaca', () {
      final legacy = {
        'id': 'L1',
        'activityId': 'kegiatan-uji',
        'title': 'Data lama',
        'createdAt': '2026-06-01T08:00:00.000',
        'updatedAt': '2026-06-01T08:00:00.000',
      };
      final restored = TaskItem.fromJson(legacy);

      expect(restored.dependsOn, isEmpty);
      expect(restored.revision, 1);
      expect(restored.completedAt, isNull);
      expect(restored.status, TaskStatus.notStarted);
    });
  });
}
