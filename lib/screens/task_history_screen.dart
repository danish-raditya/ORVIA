import 'package:flutter/material.dart';
import '../data/data_sources.dart';
import '../models/activity.dart';
import '../models/task.dart';
import '../widgets/task_tile.dart';

class TaskHistoryScreen extends StatelessWidget {
  final ActivitySource activityRepository;
  final TaskSource taskRepository;
  final VoidCallback onDataChanged;

  const TaskHistoryScreen({
    super.key,
    required this.activityRepository,
    required this.taskRepository,
    required this.onDataChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activities = activityRepository.getAllActivities();
    final completedTasks = taskRepository
        .getAllTasks()
        .where((t) => t.status == TaskStatus.completed)
        .toList();
    const primaryPurple = Color(0xFF6D28D9);

    if (completedTasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.history_edu_rounded,
                  size: 56,
                  color: primaryPurple,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Belum Ada Deliverable Selesai',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E1B4B),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tugas yang telah ditandai "Selesai" akan tersimpan dan dikelompokkan per kegiatan di halaman ini sebagai arsip evaluasi & LPJ kepanitiaan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    final Map<String, List<TaskItem>> grouped = {};
    for (final task in completedTasks) {
      grouped.putIfAbsent(task.activityId, () => []).add(task);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFC4B5FD)),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded,
                  color: primaryPurple, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Total ${completedTasks.length} deliverables telah selesai dikerjakan di seluruh kepanitiaan.',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4C1D95),
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ...grouped.entries.map((entry) {
          final activity = activities.cast<Activity?>().firstWhere(
                (a) => a?.id == entry.key,
                orElse: () => null,
              );
          final activityTitle = activity?.name ?? 'Kegiatan Lainnya';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.folder_special_rounded,
                      size: 20,
                      color: primaryPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$activityTitle (${entry.value.length} selesai)',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E1B4B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...entry.value.map(
                (task) => TaskTile(
                  task: task,
                  onStatusChanged: (newStatus) async {
                    final updated = task.copyWith(
                      status: newStatus,
                      updatedAt: DateTime.now(),
                    );
                    await taskRepository.saveTask(updated);
                    onDataChanged();
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          );
        }),
      ],
    );
  }
}
