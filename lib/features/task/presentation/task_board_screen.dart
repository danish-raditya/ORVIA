import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../member/data/member_role.dart';
import '../data/organization_task.dart';
import '../data/task_repository.dart';
import 'task_form_screen.dart';

class TaskBoardScreen extends StatefulWidget {
  final String organizationId;

  const TaskBoardScreen({
    super.key,
    required this.organizationId,
  });

  @override
  State<TaskBoardScreen> createState() => _TaskBoardScreenState();
}

class _TaskBoardScreenState extends State<TaskBoardScreen> {
  final _repository = TaskRepository();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _membershipStream;

  static const _primary = Color(0xFF6D28D9);

  @override
  void initState() {
    super.initState();

    _membershipStream = _repository.watchMyMembership(
      widget.organizationId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _membershipStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Akses keanggotaan ditolak.',
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final data = snapshot.data?.data();

        if (data == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Papan Tugas'),
            ),
            body: const Center(
              child: Text(
                'Keanggotaan tidak tersedia.',
              ),
            ),
          );
        }

        MemberRole role;

        try {
          role = MemberRole.fromValue(
            data['role'] as String,
          );
        } catch (_) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text('Role tidak valid.'),
            ),
          );
        }

        final divisionId = data['divisionId'] as String?;

        if (role == MemberRole.coordinator &&
            (divisionId == null || divisionId.isEmpty)) {
          return Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            appBar: AppBar(
              title: const Text('Papan Tugas'),
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.groups_outlined,
                      size: 64,
                      color: _primary,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Belum memiliki divisi',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Hubungi administrator untuk '
                      'menetapkan divisi kamu.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return _TaskBoardContent(
          key: ValueKey(
            '${widget.organizationId}-${role.name}-$divisionId',
          ),
          organizationId: widget.organizationId,
          role: role,
          divisionId: divisionId,
        );
      },
    );
  }
}

class _TaskBoardContent extends StatefulWidget {
  final String organizationId;
  final MemberRole role;
  final String? divisionId;

  const _TaskBoardContent({
    super.key,
    required this.organizationId,
    required this.role,
    this.divisionId,
  });

  @override
  State<_TaskBoardContent> createState() => _TaskBoardContentState();
}

class _TaskBoardContentState extends State<_TaskBoardContent> {
  final _repository = TaskRepository();

  late final Stream<List<OrganizationTask>> _taskStream;

  String _search = '';

  TaskPriority? _priorityFilter;

  final Set<String> _busyTasks = {};

  static const _primary = Color(0xFF6D28D9);

  bool get _canManage =>
      widget.role == MemberRole.admin || widget.role == MemberRole.coordinator;

  @override
  void initState() {
    super.initState();

    _taskStream = _repository.watchTasks(
      organizationId: widget.organizationId,
      role: widget.role,
      divisionId: widget.divisionId,
    );
  }

  Color _statusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return const Color(0xFF64748B);
      case TaskStatus.inProgress:
        return const Color(0xFF2563EB);
      case TaskStatus.completed:
        return const Color(0xFF059669);
    }
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return const Color(0xFF059669);
      case TaskPriority.medium:
        return const Color(0xFFD97706);
      case TaskPriority.high:
        return const Color(0xFFDC2626);
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Tanpa tenggat';

    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  void _notify(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            error ? const Color(0xFFB91C1C) : const Color(0xFF047857),
      ),
    );
  }

  Future<void> _openTaskForm({
    OrganizationTask? task,
  }) async {
    if (!_canManage) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TaskFormScreen(
          organizationId: widget.organizationId,
          role: widget.role,
          divisionId: widget.divisionId,
          task: task,
        ),
      ),
    );

    if (result == true && mounted) {
      _notify(
        task == null ? 'Task berhasil dibuat!' : 'Task berhasil diperbarui!',
      );
    }
  }

  Future<void> _changeStatus(
    OrganizationTask task,
    TaskStatus status,
  ) async {
    if (_busyTasks.contains(task.id) || task.status == status) {
      return;
    }

    setState(() => _busyTasks.add(task.id));

    try {
      await _repository.updateStatus(
        organizationId: widget.organizationId,
        taskId: task.id,
        status: status,
      );

      _notify('Status tugas diperbarui.');
    } catch (e) {
      debugPrint('[ORVIA TASK] $e');
      _notify(
        'Gagal memperbarui status: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyTasks.remove(task.id));
      }
    }
  }

  Future<void> _deleteTask(
    OrganizationTask task,
  ) async {
    if (!_canManage || _busyTasks.contains(task.id)) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text(
          'Tugas "${task.title}" akan dihapus '
          'secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    if (_busyTasks.contains(task.id)) return;

    setState(() => _busyTasks.add(task.id));

    try {
      await _repository.deleteTask(
        organizationId: widget.organizationId,
        taskId: task.id,
      );

      _notify('Task berhasil dihapus.');
    } catch (e) {
      _notify(
        'Gagal menghapus task: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyTasks.remove(task.id));
      }
    }
  }

  List<OrganizationTask> _filterTasks(
    List<OrganizationTask> tasks,
  ) {
    final keyword = _search.trim().toLowerCase();

    return tasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(keyword) ||
          task.description.toLowerCase().contains(keyword);

      final matchesPriority =
          _priorityFilter == null || task.priority == _priorityFilter;

      return matchesSearch && matchesPriority;
    }).toList();
  }

  Widget _statCard(
    String label,
    int value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 14),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(
    List<OrganizationTask> tasks,
  ) {
    final completed = tasks.where((task) => task.isCompleted).length;

    final active = tasks
        .where(
          (task) => task.status == TaskStatus.inProgress,
        )
        .length;

    final overdue = tasks.where((task) => task.isOverdue).length;

    final progress = tasks.isEmpty ? 0.0 : completed / tasks.length;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF281348),
                Color(0xFF6D28D9),
                Color(0xFF8B5CF6),
              ],
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PENYELESAIAN TUGAS',
                style: TextStyle(
                  color: Color(0xFFDDD6FE),
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.trending_up_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFC4B5FD),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '$completed of ${tasks.length} tasks completed',
                style: const TextStyle(
                  color: Color(0xFFEDE9FE),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 650 ? 4 : 2;

            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                _statCard(
                  'Total Tugas',
                  tasks.length,
                  _primary,
                  Icons.assignment_outlined,
                ),
                _statCard(
                  'Sedang Dikerjakan',
                  active,
                  const Color(0xFF2563EB),
                  Icons.timelapse_rounded,
                ),
                _statCard(
                  'Selesai',
                  completed,
                  const Color(0xFF059669),
                  Icons.check_circle_outline,
                ),
                _statCard(
                  'Terlambat',
                  overdue,
                  const Color(0xFFDC2626),
                  Icons.warning_amber_rounded,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: (value) {
            setState(() => _search = value);
          },
          decoration: const InputDecoration(
            hintText: 'Cari tugas...',
            prefixIcon: Icon(Icons.search_rounded),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Semua Tugas'),
              selected: _priorityFilter == null,
              onSelected: (_) {
                setState(() => _priorityFilter = null);
              },
            ),
            for (final priority in TaskPriority.values)
              ChoiceChip(
                label: Text(priority.label),
                selected: _priorityFilter == priority,
                onSelected: (_) {
                  setState(() {
                    _priorityFilter = priority;
                  });
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _taskCard(OrganizationTask task) {
    final priorityColor = _priorityColor(task.priority);

    final statusColor = _statusColor(task.status);

    final busy = _busyTasks.contains(task.id);

    final shortId = task.assigneeId.length > 8
        ? task.assigneeId.substring(0, 8)
        : task.assigneeId;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: task.isOverdue
              ? const Color(0xFFFECACA)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: priorityColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${task.priority.label} priority',
                  style: TextStyle(
                    color: priorityColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              if (_canManage)
                PopupMenuButton<String>(
                  enabled: !busy,
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openTaskForm(task: task);
                    }

                    if (value == 'delete') {
                      _deleteTask(task);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Ubah Tugas'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Hapus Tugas'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            task.title,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              task.description,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: task.isOverdue ? Colors.red : const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _formatDate(task.deadline),
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        task.isOverdue ? Colors.red : const Color(0xFF64748B),
                  ),
                ),
              ),
              if (task.isOverdue)
                const Text(
                  'TERLAMBAT',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const CircleAvatar(
                radius: 15,
                backgroundColor: Color(0xFFEDE9FE),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 18,
                  color: _primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  task.assigneeId == _repository.currentUid
                      ? 'Tugas saya'
                      : 'Assigned: $shortId',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          if (busy)
            const LinearProgressIndicator()
          else
            DropdownButton<TaskStatus>(
              value: task.status,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              iconEnabledColor: statusColor,
              items: TaskStatus.values.map((status) {
                return DropdownMenuItem<TaskStatus>(
                  value: status,
                  child: Row(
                    children: [
                      Icon(
                        Icons.circle,
                        color: _statusColor(status),
                        size: 10,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        status.label,
                        style: TextStyle(
                          color: _statusColor(status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (status) {
                if (status != null) {
                  _changeStatus(task, status);
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildColumn(
    TaskStatus status,
    List<OrganizationTask> tasks,
  ) {
    final group = tasks.where((task) => task.status == status).toList();

    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 10,
              horizontal: 4,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 12,
                  color: color,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    status.label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 14,
                  backgroundColor: color.withAlpha(25),
                  child: Text(
                    '${group.length}',
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (group.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    color: Color(0xFF94A3B8),
                    size: 32,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Tidak ada tugas',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final task in group) _taskCard(task),
        ],
      ),
    );
  }

  Widget _buildKanban(
    List<OrganizationTask> tasks,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 950) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final status in TaskStatus.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                    ),
                    child: _buildColumn(
                      status,
                      tasks,
                    ),
                  ),
                ),
            ],
          );
        }

        return Column(
          children: [
            for (final status in TaskStatus.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _buildColumn(
                  status,
                  tasks,
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          _canManage ? 'Kelola Tugas' : 'Tugas Saya',
        ),
        actions: [
          if (_canManage)
            IconButton(
              tooltip: 'Tambah tugas',
              onPressed: () => _openTaskForm(),
              icon: const Icon(
                Icons.add_circle_outline_rounded,
              ),
            ),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              onPressed: () => _openTaskForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah Tugas'),
            )
          : null,
      body: StreamBuilder<List<OrganizationTask>>(
        stream: _taskStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat task: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final tasks = snapshot.data ?? [];
          final filteredTasks = _filterTasks(tasks);

          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1300,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    110,
                  ),
                  children: [
                    const Text(
                      'Selesaikan pekerjaanmu.',
                      style: TextStyle(
                        fontSize: 29,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Workspace tasks · ${widget.role.label}',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 26),
                    _buildOverview(tasks),
                    const SizedBox(height: 28),
                    const Text(
                      'Papan Tugas',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildFilters(),
                    const SizedBox(height: 22),
                    if (tasks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.task_alt_rounded,
                              color: _primary,
                              size: 56,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Belum ada tugas.',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _canManage
                                  ? 'Buat tugas pertama untuk '
                                      'memulai pekerjaan tim.'
                                  : 'Tugas dari timmu akan '
                                      'muncul di sini.',
                              textAlign: TextAlign.center,
                            ),
                            if (_canManage) ...[
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: () => _openTaskForm(),
                                icon: const Icon(Icons.add),
                                label: const Text(
                                  'Buat Tugas Pertama',
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      _buildKanban(filteredTasks),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
