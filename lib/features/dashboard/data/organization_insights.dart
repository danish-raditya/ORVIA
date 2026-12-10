import '../../task/data/organization_task.dart';
import '../../activity/data/organization_activity.dart';

class OrganizationInsights {
  final List<OrganizationTask> tasks;
  final List<OrganizationActivity> activities;

  OrganizationInsights({
    required this.tasks,
    required this.activities,
  });

  int get totalTasks => tasks.length;

  int get completedTasks => tasks
      .where(
        (task) => task.status == TaskStatus.completed,
      )
      .length;

  int get pendingTasks => tasks
      .where(
        (task) => task.status == TaskStatus.todo,
      )
      .length;

  int get inProgressTasks => tasks
      .where(
        (task) => task.status == TaskStatus.inProgress,
      )
      .length;

  int get activeTasks => totalTasks - completedTasks;

  int get overdueTasks => tasks.where((task) => task.isOverdue).length;

  double get completionRate {
    if (totalTasks == 0) return 0;
    return completedTasks / totalTasks;
  }

  int get completionPercentage => (completionRate * 100).round();

  int get completedOnTime {
    return tasks.where((task) {
      final deadline = task.deadline;
      final completedAt = task.completedAt;

      return task.isCompleted &&
          deadline != null &&
          completedAt != null &&
          !completedAt.isAfter(deadline);
    }).length;
  }

  int get completedWithDeadline {
    return tasks.where((task) {
      return task.isCompleted &&
          task.deadline != null &&
          task.completedAt != null;
    }).length;
  }

  double? get onTimeRate {
    if (completedWithDeadline == 0) return null;
    return completedOnTime / completedWithDeadline;
  }

  int get upcomingActivities => activities
      .where(
        (activity) => activity.isUpcoming,
      )
      .length;

  double priorityScore(OrganizationTask task) {
    final now = DateTime.now();

    double score = 0;

    switch (task.priority) {
      case TaskPriority.low:
        score += 10;
        break;

      case TaskPriority.medium:
        score += 25;
        break;

      case TaskPriority.high:
        score += 40;
        break;
    }

    final deadline = task.deadline;

    if (deadline != null) {
      final hours = deadline.difference(now).inHours;

      if (deadline.isBefore(now)) {
        score += 100;
      } else if (hours <= 24) {
        score += 60;
      } else if (hours <= 72) {
        score += 35;
      } else if (hours <= 168) {
        score += 15;
      }
    }

    if (task.status == TaskStatus.inProgress) {
      score += 5;
    }

    return score;
  }

  List<OrganizationTask> get recommendedTasks {
    final result = tasks.where((task) => !task.isCompleted).toList();

    result.sort((a, b) {
      final comparison = priorityScore(b).compareTo(priorityScore(a));

      if (comparison != 0) return comparison;

      final aDeadline = a.deadline;
      final bDeadline = b.deadline;

      if (aDeadline != null && bDeadline != null) {
        final dateComparison = aDeadline.compareTo(bDeadline);

        if (dateComparison != 0) {
          return dateComparison;
        }
      } else if (aDeadline != null) {
        return -1;
      } else if (bDeadline != null) {
        return 1;
      }

      return a.id.compareTo(b.id);
    });

    return result;
  }

  List<OrganizationActivity> get upcomingAgenda {
    final result = activities
        .where(
          (activity) => !activity.isFinished,
        )
        .toList();

    result.sort(
      (a, b) => a.startAt.compareTo(b.startAt),
    );

    return result;
  }

  List<String> get scheduleConflicts {
    final conflicts = <String>[];

    for (int i = 0; i < activities.length; i++) {
      for (int j = i + 1; j < activities.length; j++) {
        final first = activities[i];
        final second = activities[j];

        if (first.isFinished || second.isFinished) {
          continue;
        }

        final relatedDivision = first.divisionId == null ||
            second.divisionId == null ||
            first.divisionId == second.divisionId;

        final sameLocation = first.location.trim().isNotEmpty &&
            first.location.trim().toLowerCase() ==
                second.location.trim().toLowerCase();

        if ((relatedDivision || sameLocation) && first.conflictsWith(second)) {
          conflicts.add(
            '${first.name} bertabrakan dengan '
            '${second.name}.',
          );
        }
      }
    }

    return conflicts;
  }

  List<int> get weeklyCompletion {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    return List.generate(7, (index) {
      final date = DateTime(
        today.year,
        today.month,
        today.day - (6 - index),
      );

      final next = DateTime(
        date.year,
        date.month,
        date.day + 1,
      );

      return tasks.where((task) {
        final completedAt = task.completedAt;

        return task.isCompleted &&
            completedAt != null &&
            !completedAt.isBefore(date) &&
            completedAt.isBefore(next);
      }).length;
    });
  }

  Map<String, List<OrganizationTask>> get tasksByAssignee {
    final result = <String, List<OrganizationTask>>{};

    for (final task in tasks) {
      result
          .putIfAbsent(
            task.assigneeId,
            () => <OrganizationTask>[],
          )
          .add(task);
    }

    return result;
  }
}
