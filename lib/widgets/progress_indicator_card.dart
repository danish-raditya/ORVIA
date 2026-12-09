import 'package:flutter/material.dart';
import '../models/task.dart';

class ProgressIndicatorCard extends StatelessWidget {
  final List<TaskItem> tasks;
  final String title;

  const ProgressIndicatorCard({
    super.key,
    required this.tasks,
    this.title = 'Progres Persiapan Kegiatan',
  });

  @override
  Widget build(BuildContext context) {
    final progress = calculateProgress(tasks);
    final percentage = (progress * 100).round();

    final completedCount =
        tasks.where((t) => t.status == TaskStatus.completed).length;
    final inProgressCount =
        tasks.where((t) => t.status == TaskStatus.inProgress).length;
    final notStartedCount =
        tasks.where((t) => t.status == TaskStatus.notStarted).length;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6D28D9), // Vibrant Royal Violet
            Color(0xFF4F46E5), // Indigo Accent
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6D28D9).withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tasks.isEmpty
                          ? 'Belum ada deliverable terdaftar'
                          : '$completedCount dari ${tasks.length} deliverable selesai',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '$percentage%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF34D399)), // Emerald mint on purple
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatCapsule(
                icon: Icons.check_circle_rounded,
                label: '$completedCount Selesai',
                color: const Color(0xFF34D399),
              ),
              const SizedBox(width: 8),
              _StatCapsule(
                icon: Icons.sync_rounded,
                label: '$inProgressCount Dikerjakan',
                color: const Color(0xFF93C5FD),
              ),
              const SizedBox(width: 8),
              _StatCapsule(
                icon: Icons.schedule_rounded,
                label: '$notStartedCount Belum',
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCapsule extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatCapsule({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
