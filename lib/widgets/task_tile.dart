import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';

class TaskTile extends StatelessWidget {
  final TaskItem task;
  final String? activityName;
  final List<String> blockedByNames;
  final ValueChanged<TaskStatus>? onStatusChanged;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const TaskTile({
    super.key,
    required this.task,
    this.activityName,
    this.blockedByNames = const [],
    this.onStatusChanged,
    this.onTap,
    this.onDelete,
  });

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.high:
        return Colors.red.shade700;
      case TaskPriority.medium:
        return const Color(0xFFD97706); // Amber
      case TaskPriority.low:
        return const Color(0xFF7C3AED); // Soft purple
    }
  }

  Color _statusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.completed:
        return const Color(0xFF059669); // Emerald
      case TaskStatus.inProgress:
        return const Color(0xFF4F46E5); // Indigo
      case TaskStatus.notStarted:
        return const Color(0xFF6B7280); // Gray
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == TaskStatus.completed;
    final now = DateTime.now();
    final isOverdue =
        task.deadline != null && task.deadline!.isBefore(now) && !isCompleted;
    const primaryPurple = Color(0xFF6D28D9);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isOverdue ? Colors.red.shade300 : const Color(0xFFE9D5FF),
          width: 1.1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: isCompleted,
                    activeColor: primaryPurple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onChanged: onStatusChanged == null
                        ? null
                        : (checked) {
                            onStatusChanged!(
                              (checked ?? false)
                                  ? TaskStatus.completed
                                  : TaskStatus.notStarted,
                            );
                          },
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (activityName != null) ...[
                            Text(
                              activityName!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: primaryPurple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: isCompleted
                                  ? const Color(0xFF9CA3AF)
                                  : const Color(0xFF1E1B4B),
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (task.note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              task.note,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      color: Colors.red.shade600,
                      tooltip: 'Hapus Task',
                      onPressed: onDelete,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Badge(
                    icon: Icons.flag_rounded,
                    label: 'Prioritas: ${task.priority.label}',
                    color: _priorityColor(task.priority),
                  ),
                  if (onStatusChanged != null)
                    PopupMenuButton<TaskStatus>(
                      tooltip: 'Ubah Status Pengerjaan',
                      onSelected: onStatusChanged,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      itemBuilder: (context) => TaskStatus.values
                          .map(
                            (st) => PopupMenuItem(
                              value: st,
                              child: Text(st.label),
                            ),
                          )
                          .toList(),
                      child: _Badge(
                        icon: Icons.sync_rounded,
                        label: task.status.label,
                        color: _statusColor(task.status),
                      ),
                    )
                  else
                    _Badge(
                      icon: Icons.check_circle_outline_rounded,
                      label: task.status.label,
                      color: _statusColor(task.status),
                    ),
                  if (blockedByNames.isNotEmpty)
                    _Badge(
                      icon: Icons.lock_clock_outlined,
                      label: 'Menunggu: ${blockedByNames.join(', ')}',
                      color: const Color(0xFFD97706),
                    ),
                  if (task.deadline != null)
                    _Badge(
                      icon: isOverdue
                          ? Icons.warning_amber_rounded
                          : Icons.schedule_rounded,
                      label: DateFormat('dd MMM yyyy, HH:mm')
                          .format(task.deadline!),
                      color: isOverdue
                          ? Colors.red.shade800
                          : const Color(0xFF4B5563),
                    ),
                  if (task.assignee != null && task.assignee!.trim().isNotEmpty)
                    _Badge(
                      icon: Icons.person_outline_rounded,
                      label: task.assignee!,
                      color: const Color(0xFF6D28D9),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Badge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
