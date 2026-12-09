import '../models/task.dart';

/// Hasil penjadwalan dependensi untuk sekumpulan task dalam satu kegiatan.
///
/// Penjadwalan di sini bersifat diskret (bukan estimasi durasi): task
/// diurutkan secara topologis (prasyarat lebih dulu), lalu ditandai
/// terhambat bila ada prasyarat yang belum selesai.
class TaskSchedule {
  const TaskSchedule({
    required this.ordered,
    required this.blockedBy,
    required this.cycleTaskIds,
    required this.missingDependencyIds,
  });

  final List<TaskItem> ordered;

  /// taskId -> daftar ID prasyarat yang belum berstatus selesai.
  final Map<String, List<String>> blockedBy;

  /// ID yang terlibat dalam siklus dependensi (kosong bila graf valid).
  final Set<String> cycleTaskIds;

  /// ID prasyarat yang tidak lagi ada di koleksi (data yatim).
  final Set<String> missingDependencyIds;

  bool get hasCycle => cycleTaskIds.isNotEmpty;

  bool isBlocked(String taskId) => blockersOf(taskId).isNotEmpty;

  List<String> blockersOf(String taskId) => blockedBy[taskId] ?? const [];
}

/// Membangun jadwal dari daftar task. Prasyarat yang tidak ditemukan
/// diabaikan agar data lama tidak membuat seluruh kegiatan terkunci.
TaskSchedule buildSchedule(List<TaskItem> tasks) {
  final byId = {for (final task in tasks) task.id: task};
  final dependencies = <String, List<String>>{};
  final missing = <String>{};

  for (final task in tasks) {
    final valid = <String>[];
    for (final dependencyId in task.dependsOn) {
      if (dependencyId == task.id) {
        // Dependensi ke diri sendiri diperlakukan sebagai siklus.
        valid.add(dependencyId);
      } else if (byId.containsKey(dependencyId)) {
        valid.add(dependencyId);
      } else {
        missing.add(dependencyId);
      }
    }
    dependencies[task.id] = valid;
  }

  final cycleIds = _findCycleNodes(tasks, dependencies);

  final blockedBy = <String, List<String>>{};
  for (final task in tasks) {
    if (task.status == TaskStatus.completed) {
      blockedBy[task.id] = const [];
      continue;
    }
    final blockers = <String>[];
    for (final dependencyId in dependencies[task.id]!) {
      final dependency = byId[dependencyId];
      if (dependencyId == task.id) {
        blockers.add(dependencyId);
      } else if (dependency != null &&
          dependency.status != TaskStatus.completed) {
        blockers.add(dependencyId);
      }
    }
    blockedBy[task.id] = blockers;
  }

  final ordered = _topologicalOrder(tasks, dependencies, byId, cycleIds);

  return TaskSchedule(
    ordered: ordered,
    blockedBy: blockedBy,
    cycleTaskIds: cycleIds,
    missingDependencyIds: missing,
  );
}

/// Mengembalikan true bila menambahkan [newDependencies] ke [taskId] akan
/// membentuk siklus (termasuk dependensi ke diri sendiri).
bool wouldCreateCycle(
  List<TaskItem> tasks,
  String taskId,
  Iterable<String> newDependencies,
) {
  final dependencies = <String, List<String>>{
    for (final task in tasks)
      task.id: task.dependsOn.where((id) => id != task.id).toList(),
  };

  final proposed = <String>{...newDependencies}..remove(taskId);
  dependencies[taskId] = proposed.toList();

  bool reaches(String from, String target, Set<String> visited) {
    if (from == target) return true;
    if (!visited.add(from)) return false;
    for (final next in dependencies[from] ?? const <String>[]) {
      if (reaches(next, target, visited)) return true;
    }
    return false;
  }

  for (final dependencyId in proposed) {
    if (reaches(dependencyId, taskId, <String>{})) return true;
  }
  return false;
}

List<TaskItem> _topologicalOrder(
  List<TaskItem> tasks,
  Map<String, List<String>> dependencies,
  Map<String, TaskItem> byId,
  Set<String> cycleIds,
) {
  final remaining = <String, int>{
    for (final task in tasks) task.id: dependencies[task.id]!.length,
  };
  final dependents = <String, List<String>>{};
  for (final task in tasks) {
    for (final dependencyId in dependencies[task.id]!) {
      dependents.putIfAbsent(dependencyId, () => <String>[]).add(task.id);
    }
  }

  final emitted = <String>{};
  final result = <TaskItem>[];

  // Kahn per level: seluruh task yang siap pada satu level diurutkan dengan
  // pembanding yang sama seperti sebelumnya, lalu dependennya dihitung.
  // Pencarian dependen memakai peta sehingga tidak lagi memindai seluruh
  // daftar task pada setiap level (O(n + e) alih-alih O(n^2)).
  var ready = tasks
      .where((task) =>
          !cycleIds.contains(task.id) && (remaining[task.id] ?? 0) == 0)
      .toList()
    ..sort(_compareTasks);

  while (ready.isNotEmpty) {
    final next = <TaskItem>[];
    for (final task in ready) {
      if (!emitted.add(task.id)) continue;
      result.add(task);
      for (final dependentId in dependents[task.id] ?? const <String>[]) {
        final left = (remaining[dependentId] ?? 1) - 1;
        remaining[dependentId] = left;
        if (left == 0 && !cycleIds.contains(dependentId)) {
          final dependent = byId[dependentId];
          if (dependent != null) next.add(dependent);
        }
      }
    }
    next.sort(_compareTasks);
    ready = next;
  }

  if (result.length < tasks.length) {
    // Sisa node berada dalam siklus; tetap tampilkan agar tidak hilang.
    final leftovers = tasks
        .where((task) => !emitted.contains(task.id))
        .toList()
      ..sort(_compareTasks);
    result.addAll(leftovers);
  }

  return result;
}

Set<String> _findCycleNodes(
  List<TaskItem> tasks,
  Map<String, List<String>> dependencies,
) {
  final state = <String, int>{}; // 1 = sedang dikunjungi, 2 = selesai
  final stack = <String>[];
  final cycleIds = <String>{};

  void visit(String id) {
    state[id] = 1;
    stack.add(id);
    for (final dependencyId in dependencies[id] ?? const <String>[]) {
      if (state[dependencyId] == null) {
        visit(dependencyId);
      } else if (state[dependencyId] == 1) {
        final start = stack.indexOf(dependencyId);
        if (start >= 0) {
          cycleIds.addAll(stack.sublist(start));
        }
      }
    }
    stack.removeLast();
    state[id] = 2;
  }

  for (final task in tasks) {
    if (state[task.id] == null) visit(task.id);
  }
  return cycleIds;
}

int _compareTasks(TaskItem a, TaskItem b) {
  final deadlineA = a.deadline;
  final deadlineB = b.deadline;
  if (deadlineA != null && deadlineB != null) {
    final byDeadline = deadlineA.compareTo(deadlineB);
    if (byDeadline != 0) return byDeadline;
  } else if (deadlineA != null) {
    return -1;
  } else if (deadlineB != null) {
    return 1;
  }

  final byPriority = b.priority.rank.compareTo(a.priority.rank);
  if (byPriority != 0) return byPriority;
  return a.title.toLowerCase().compareTo(b.title.toLowerCase());
}
