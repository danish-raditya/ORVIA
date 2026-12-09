import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/cloud_data_store.dart';
import '../data/data_sources.dart';
import '../data/local_storage_service.dart';
import '../logic/productivity_evaluator.dart';
import '../logic/task_scheduler.dart';
import '../models/activity.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../services/reminder_service.dart';
import '../widgets/progress_indicator_card.dart';
import '../widgets/productivity_card.dart';
import '../widgets/task_tile.dart';
import 'activity_form_screen.dart';
import 'task_form_screen.dart';

class ActivityDetailScreen extends StatefulWidget {
  final Activity activity;
  final User currentUser;
  final ActivitySource activityRepository;
  final TaskSource taskRepository;
  final LocalStorageService storageService;
  final CloudDataStore? cloudStore;

  const ActivityDetailScreen({
    super.key,
    required this.activity,
    required this.currentUser,
    required this.activityRepository,
    required this.taskRepository,
    required this.storageService,
    this.cloudStore,
  });

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  late Activity _activity;
  List<TaskItem> _tasks = [];

  TaskStatus? _selectedStatus;
  TaskPriority? _selectedPriority;
  late bool _filterMyTasksOnly;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _filterMyTasksOnly = widget.currentUser.role == UserRole.member;
    _loadTasks();
  }

  void _loadTasks() {
    setState(() {
      _tasks = widget.taskRepository.getTasksByActivity(_activity.id);
    });
  }

  bool _isTaskAssignedToMe(TaskItem task) {
    if (task.assignee == null || task.assignee!.trim().isEmpty) return false;
    final assignee = task.assignee!.toLowerCase();
    final userName = widget.currentUser.name.toLowerCase();
    final userDiv = widget.currentUser.division.toLowerCase();

    return assignee.contains(userName) ||
        userName
            .split(' ')
            .any((part) => part.length > 2 && assignee.contains(part)) ||
        assignee.contains(userDiv) ||
        userDiv.contains(assignee);
  }

  List<TaskItem> get _filteredAndSortedTasks {
    final filteredTasks = _tasks.where((task) {
      final matchesStatus =
          _selectedStatus == null || task.status == _selectedStatus;
      final matchesPriority =
          _selectedPriority == null || task.priority == _selectedPriority;
      final matchesAssignee = !_filterMyTasksOnly || _isTaskAssignedToMe(task);
      return matchesStatus && matchesPriority && matchesAssignee;
    }).toList();

    final ordering = _scheduleOrder();
    filteredTasks.sort((a, b) {
      final byOrder = (ordering[a.id] ?? 0).compareTo(ordering[b.id] ?? 0);
      if (byOrder != 0) return byOrder;
      if (a.deadline == null && b.deadline == null) return 0;
      if (a.deadline == null) return 1;
      if (b.deadline == null) return -1;
      return a.deadline!.compareTo(b.deadline!);
    });

    return filteredTasks;
  }

  /// Posisi task pada urutan penjadwalan dependensi (prasyarat lebih dulu).
  Map<String, int> _scheduleOrder() {
    final ordered = buildSchedule(_tasks).ordered;
    final positions = <String, int>{};
    for (var i = 0; i < ordered.length; i++) {
      positions[ordered[i].id] = i;
    }
    return positions;
  }

  Future<void> _addOrEditTask([TaskItem? existingTask]) async {
    if (existingTask != null && !widget.currentUser.role.canEditTask) {
      _showTaskDetailReadOnly(existingTask);
      return;
    }

    if (existingTask == null && !widget.currentUser.role.canCreateTask) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hanya Project Director atau Division Lead yang dapat menambah task.',
          ),
        ),
      );
      return;
    }

    final result = await Navigator.of(context).push<TaskItem>(
      MaterialPageRoute(
        builder: (_) => TaskFormScreen(
          activityId: _activity.id,
          initialTask: existingTask,
          siblingTasks: _tasks,
        ),
      ),
    );

    if (result != null) {
      // Jalur formulir juga harus menghormati prasyarat: status yang belum
      // dimulai boleh disimpan, tetapi status berjalan/selesai ditolak bila
      // prasyarat pada versi task yang baru masih belum selesai.
      final candidate = <TaskItem>[..._tasks];
      final index = candidate.indexWhere((task) => task.id == result.id);
      if (index >= 0) {
        candidate[index] = result;
      } else {
        candidate.add(result);
      }
      final schedule = buildSchedule(candidate);
      if (result.status != TaskStatus.notStarted &&
          schedule.isBlocked(result.id)) {
        final blockers = schedule
            .blockersOf(result.id)
            .map((id) => candidate
                .firstWhere((task) => task.id == id,
                    orElse: () => result)
                .title)
            .join(', ');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Task masih terhambat. Selesaikan prasyarat berikut lebih dulu: '
              '$blockers.',
            ),
          ),
        );
        return;
      }

      await widget.taskRepository.saveTask(result);
      final reminderEnabled = widget.storageService.isReminderEnabled();
      final scheduled = await ReminderService().scheduleTaskReminder(
        task: result,
        activityName: _activity.name,
        isReminderEnabledInSettings: reminderEnabled,
      );

      _loadTasks();
      if (!mounted) return;

      String message = 'Task "${result.title}" berhasil disimpan.';
      if (result.deadline != null && reminderEnabled) {
        message += scheduled
            ? ' Reminder lokal telah dijadwalkan.'
            : ' (Catatan: Izin notifikasi belum aktif atau waktu sudah lewat).';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _showTaskDetailReadOnly(TaskItem task) {
    const primaryPurple = Color(0xFF6D28D9);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.assignment_outlined,
                      color: primaryPurple),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    task.title,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E1B4B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (task.assignee != null)
              _DetailRow(
                icon: Icons.person_rounded,
                label: 'Penanggung Jawab',
                value: task.assignee!,
              ),
            if (task.deadline != null)
              _DetailRow(
                icon: Icons.alarm_rounded,
                label: 'Target Deadline',
                value: DateFormat('dd MMM yyyy, HH:mm').format(task.deadline!),
              ),
            _DetailRow(
              icon: Icons.flag_rounded,
              label: 'Tingkat Prioritas',
              value: task.priority.label,
            ),
            _DetailRow(
              icon: Icons.sync_rounded,
              label: 'Status Pengerjaan',
              value: task.status.label,
            ),
            if (task.note.isNotEmpty) ...[
              const SizedBox(height: 6),
              _DetailRow(
                icon: Icons.note_alt_outlined,
                label: 'Catatan Teknis',
                value: task.note,
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 20, color: primaryPurple),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Sebagai Field Contributor (Member), Anda dapat memperbarui status pengerjaan checklist langsung dari daftar di layar.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4C1D95),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                style: FilledButton.styleFrom(
                  backgroundColor: primaryPurple,
                ),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateTaskStatus(TaskItem task, TaskStatus newStatus) async {
    final schedule = buildSchedule(_tasks);
    if (newStatus != TaskStatus.notStarted && schedule.isBlocked(task.id)) {
      final blockers = schedule
          .blockersOf(task.id)
          .map((id) => _tasks.firstWhere((t) => t.id == id).title)
          .join(', ');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Task masih terhambat. Selesaikan prasyarat berikut lebih dulu: '
            '$blockers.',
          ),
        ),
      );
      return;
    }

    final updated = task.copyWith(
      status: newStatus,
      updatedAt: DateTime.now(),
      completedAt:
          newStatus == TaskStatus.completed ? DateTime.now() : null,
      clearCompletedAt: newStatus != TaskStatus.completed,
    );
    await widget.taskRepository.saveTask(updated);

    if (newStatus == TaskStatus.completed) {
      await ReminderService().cancelTaskReminder(task.id);
    } else {
      await ReminderService().scheduleTaskReminder(
        task: updated,
        activityName: _activity.name,
        isReminderEnabledInSettings: widget.storageService.isReminderEnabled(),
      );
    }

    _loadTasks();
  }

  Future<void> _deleteTask(TaskItem task) async {
    if (!widget.currentUser.role.canDeleteTask) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Deliverable Task?'),
        content: Text('Apakah Anda yakin ingin menghapus "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.taskRepository.deleteTask(task.id);
      await ReminderService().cancelTaskReminder(task.id);
      _loadTasks();
    }
  }

  Future<void> _editActivity() async {
    if (!widget.currentUser.role.canManageActivities) return;

    final updated = await Navigator.of(context).push<Activity>(
      MaterialPageRoute(
        builder: (_) => ActivityFormScreen(initialActivity: _activity),
      ),
    );
    if (updated != null) {
      await widget.activityRepository.saveActivity(updated);
      setState(() {
        _activity = updated;
      });
    }
  }

  Widget _buildContent(BuildContext context) {
    final visibleTasks = _filteredAndSortedTasks;
    final eventDateStr =
        DateFormat('EEEE, dd MMMM yyyy').format(_activity.eventDate);
    final canManageActivity = widget.currentUser.role.canManageActivities;
    final canCreateTask = widget.currentUser.role.canCreateTask;
    final canDeleteTask = widget.currentUser.role.canDeleteTask;
    final schedule = buildSchedule(_tasks);
    final productivity = evaluateProductivity(_tasks);
    final taskById = {for (final task in _tasks) task.id: task};
    const primaryPurple = Color(0xFF6D28D9);

    return Scaffold(
      appBar: AppBar(
        title: Text(_activity.name),
        actions: [
          if (canManageActivity)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Ubah Informasi Kegiatan (Project Director)',
              onPressed: _editActivity,
            ),
        ],
      ),
      floatingActionButton: canCreateTask
          ? FloatingActionButton.extended(
              onPressed: () => _addOrEditTask(),
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Tambah Task'),
              backgroundColor: primaryPurple,
              foregroundColor: Colors.white,
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        children: [
          // Banner Info Kegiatan Ungu
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE9D5FF), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded,
                        size: 20, color: primaryPurple),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Jadwal Pelaksanaan: $eventDateStr',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E1B4B),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_activity.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _activity.description,
                    style: const TextStyle(
                      color: Color(0xFF4B5563),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          ProgressIndicatorCard(tasks: _tasks),
          const SizedBox(height: 12),
          ProductivityCard(report: productivity, schedule: schedule),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter & Pencarian Deliverables',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  color: Color(0xFF1E1B4B),
                ),
              ),
              FilterChip(
                avatar: Icon(
                  _filterMyTasksOnly ? Icons.person : Icons.people_outline,
                  size: 15,
                  color: _filterMyTasksOnly ? Colors.white : primaryPurple,
                ),
                label: Text(
                  _filterMyTasksOnly ? 'Tugas Saya' : 'Semua Divisi',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: _filterMyTasksOnly ? Colors.white : primaryPurple,
                  ),
                ),
                selected: _filterMyTasksOnly,
                selectedColor: primaryPurple,
                backgroundColor: const Color(0xFFEDE9FE),
                onSelected: (val) {
                  setState(() => _filterMyTasksOnly = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua Status'),
                  selected: _selectedStatus == null,
                  selectedColor: const Color(0xFFDDD6FE),
                  onSelected: (_) => setState(() => _selectedStatus = null),
                ),
                const SizedBox(width: 8),
                ...TaskStatus.values.map(
                  (st) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(st.label),
                      selected: _selectedStatus == st,
                      selectedColor: const Color(0xFFDDD6FE),
                      onSelected: (selected) {
                        setState(() => _selectedStatus = selected ? st : null);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua Prioritas'),
                  selected: _selectedPriority == null,
                  selectedColor: const Color(0xFFDDD6FE),
                  onSelected: (_) => setState(() => _selectedPriority = null),
                ),
                const SizedBox(width: 8),
                ...TaskPriority.values.map(
                  (pr) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text('Prioritas ${pr.label}'),
                      selected: _selectedPriority == pr,
                      selectedColor: const Color(0xFFDDD6FE),
                      onSelected: (selected) {
                        setState(
                            () => _selectedPriority = selected ? pr : null);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (visibleTasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 48,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _tasks.isEmpty
                          ? (canCreateTask
                              ? 'Belum ada task pada kegiatan ini.\nTekan tombol "+ Tambah Task" di kanan bawah.'
                              : 'Belum ada task yang dialokasikan pada kegiatan ini.')
                          : 'Tidak ada task yang sesuai dengan kriteria filter.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
            )
          else
            ...visibleTasks.map(
              (task) => TaskTile(
                task: task,
                blockedByNames: schedule
                    .blockersOf(task.id)
                    .map((id) => taskById[id]?.title ?? id)
                    .toList(),
                onTap: () => _addOrEditTask(task),
                onStatusChanged: (newStatus) =>
                    _updateTaskStatus(task, newStatus),
                onDelete: canDeleteTask ? () => _deleteTask(task) : null,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TaskItem>>(
      valueListenable: widget.taskRepository.tasksNotifier,
      builder: (context, tasks, _) {
        _tasks =
            tasks.where((task) => task.activityId == _activity.id).toList();
        return _buildContent(context);
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6D28D9)),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4B5563),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1B4B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
