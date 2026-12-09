import 'dart:async';

import 'package:flutter/material.dart';
import '../data/cloud_data_store.dart';
import '../data/data_sources.dart';
import '../data/local_storage_service.dart';
import '../logic/productivity_evaluator.dart';
import '../logic/task_scheduler.dart';
import '../models/activity.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/reminder_service.dart';
import '../widgets/activity_card.dart';
import '../widgets/productivity_card.dart';
import '../widgets/progress_indicator_card.dart';
import '../widgets/task_tile.dart';
import 'activity_detail_screen.dart';
import 'activity_form_screen.dart';
import 'login_screen.dart';
import 'settings_screen.dart';
import 'task_history_screen.dart';

class DashboardScreen extends StatefulWidget {
  final User currentUser;
  final AuthService authService;
  final LocalStorageService storageService;
  final ActivitySource activityRepository;
  final TaskSource taskRepository;
  final CloudDataStore? cloudStore;

  const DashboardScreen({
    super.key,
    required this.currentUser,
    required this.authService,
    required this.storageService,
    required this.activityRepository,
    required this.taskRepository,
    this.cloudStore,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late User _currentUser;
  int _currentIndex = 0;
  List<Activity> _activities = [];
  List<TaskItem> _allTasks = [];
  late bool _filterMyTasksOnly;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.currentUser;
    // Jika Member atau Coordinator, otomatis prioritaskan tugas divisinya/dirinya
    _filterMyTasksOnly = _currentUser.role == UserRole.member;
    unawaited(widget.cloudStore?.cloud.ensureUserProfile(_currentUser) ??
        Future.value());
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _activities = widget.activityRepository.getAllActivities();
      _allTasks = widget.taskRepository.getAllTasks();
    });
  }

  void _updateCurrentUser(User newUser) {
    setState(() {
      _currentUser = newUser;
      _filterMyTasksOnly = newUser.role == UserRole.member;
    });
  }

  bool _isTaskAssignedToMe(TaskItem task) {
    if (task.assignee == null || task.assignee!.trim().isEmpty) return false;
    final assignee = task.assignee!.toLowerCase();
    final userName = _currentUser.name.toLowerCase();
    final userDiv = _currentUser.division.toLowerCase();

    return assignee.contains(userName) ||
        userName
            .split(' ')
            .any((part) => part.length > 2 && assignee.contains(part)) ||
        assignee.contains(userDiv) ||
        userDiv.contains(assignee);
  }

  List<TaskItem> get _upcomingUrgentTasks {
    var incomplete = _allTasks
        .where((t) => t.status != TaskStatus.completed && t.deadline != null)
        .toList();

    if (_filterMyTasksOnly) {
      incomplete = incomplete.where(_isTaskAssignedToMe).toList();
    }

    incomplete.sort((a, b) => a.deadline!.compareTo(b.deadline!));
    return incomplete.take(5).toList();
  }

  Future<void> _createNewActivity() async {
    if (!_currentUser.role.canManageActivities) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hanya Project Director / Ketua yang dapat membuat kegiatan baru.',
          ),
        ),
      );
      return;
    }

    final created = await Navigator.of(context).push<Activity>(
      MaterialPageRoute(builder: (_) => const ActivityFormScreen()),
    );
    if (created != null) {
      await widget.activityRepository.saveActivity(created);
      _refreshData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kegiatan "${created.name}" berhasil ditambahkan.'),
        ),
      );
    }
  }

  Future<void> _editActivity(Activity activity) async {
    if (!_currentUser.role.canManageActivities) return;

    final updated = await Navigator.of(context).push<Activity>(
      MaterialPageRoute(
        builder: (_) => ActivityFormScreen(initialActivity: activity),
      ),
    );
    if (updated != null) {
      await widget.activityRepository.saveActivity(updated);
      _refreshData();
    }
  }

  Future<void> _deleteActivity(Activity activity) async {
    if (!_currentUser.role.canManageActivities) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Program Kegiatan?'),
        content: Text(
          'Menghapus "${activity.name}" akan menghapus seluruh deliverables & membatalkan notifikasi reminder di dalamnya.',
        ),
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
      final removedTasks =
          await widget.taskRepository.deleteTasksByActivity(activity.id);
      for (final task in removedTasks) {
        await ReminderService().cancelTaskReminder(task.id);
      }
      await widget.activityRepository.deleteActivity(activity.id);
      _refreshData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kegiatan "${activity.name}" beserta ${removedTasks.length} task dihapus.',
          ),
        ),
      );
    }
  }

  Future<void> _openActivityDetail(Activity activity) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActivityDetailScreen(
          activity: activity,
          currentUser: _currentUser,
          activityRepository: widget.activityRepository,
          taskRepository: widget.taskRepository,
          storageService: widget.storageService,
          cloudStore: widget.cloudStore,
        ),
      ),
    );
    _refreshData();
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Sesi Anda akan diakhiri dan diarahkan kembali ke halaman login.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.authService.logout();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            authService: widget.authService,
            storageService: widget.storageService,
            activityRepository: widget.activityRepository,
            taskRepository: widget.taskRepository,
            cloudStore: widget.cloudStore,
          ),
        ),
      );
    }
  }

  void _showQuickSwitchRoleSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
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
                  child: const Icon(Icons.swap_horiz_rounded,
                      color: Color(0xFF6D28D9)),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Beralih Akun / Role Demonstrasi',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Live switch role untuk uji coba hak akses seketika',
                      style:
                          TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...AuthService.presetAccounts.map((acc) {
              final isCurrent = acc.user.id == _currentUser.id;
              final role = acc.user.role;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isCurrent
                        ? const Color(0xFF6D28D9)
                        : const Color(0xFFE9D5FF),
                    width: isCurrent ? 2 : 1,
                  ),
                  color: isCurrent ? const Color(0xFFF5F3FF) : Colors.white,
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: role.color.withValues(alpha: 0.15),
                    child: Icon(role.icon, color: role.color, size: 20),
                  ),
                  title: Text(
                    acc.user.name,
                    style: TextStyle(
                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    '${role.label} (${role.internationalLabel})',
                    style: TextStyle(fontSize: 11.5, color: role.color),
                  ),
                  trailing: isCurrent
                      ? const Chip(
                          label: Text('Aktif', style: TextStyle(fontSize: 11)),
                          backgroundColor: Color(0xFFDDD6FE),
                        )
                      : FilledButton.tonal(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await widget.authService.quickLoginAs(acc.user);
                            _updateCurrentUser(acc.user);
                            _refreshData();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Beralih ke role "${role.label}" (${acc.user.name})',
                                ),
                              ),
                            );
                          },
                          child: const Text('Ganti',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfileHeader() {
    final role = _currentUser.role;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            role.color,
            role.secondaryColor,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: role.color.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withValues(alpha: 0.22),
                child: Icon(role.icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _currentUser.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            role.shortLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_currentUser.division} • NIM: ${_currentUser.nim}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 11.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.swap_horiz_rounded, color: Colors.white),
                tooltip: 'Ganti Role Demo',
                onPressed: _showQuickSwitchRoleSheet,
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                tooltip: 'Keluar',
                onPressed: _handleLogout,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined,
                    size: 14, color: Color(0xFFC4B5FD)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${role.internationalLabel}: ${role.description}',
                    style: const TextStyle(
                      color: Color(0xFFF3E8FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    final urgentTasks = _upcomingUrgentTasks;
    final activityMap = {for (var a in _activities) a.id: a.name};
    final canManage = _currentUser.role.canManageActivities;
    const primaryPurple = Color(0xFF6D28D9);

    // Hitung deliverable milik user saat ini
    final myTasks = _allTasks.where(_isTaskAssignedToMe).toList();
    final myCompleted =
        myTasks.where((t) => t.status == TaskStatus.completed).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        _buildUserProfileHeader(),
        ProgressIndicatorCard(
          tasks: _allTasks,
          title: 'Ringkasan Progres Seluruh Kegiatan',
        ),
        const SizedBox(height: 12),
        ProductivityCard(
          report: evaluateProductivity(_allTasks),
          schedule: buildSchedule(_allTasks),
        ),
        const SizedBox(height: 16),

        // Role-Specific Metric Pill Section
        if (_currentUser.role == UserRole.member)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F3FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDDD6FE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.person_pin_circle_rounded,
                    color: primaryPurple, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Beban Kerja Anda: $myCompleted dari ${myTasks.length} deliverable telah diselesaikan.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4C1D95),
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (_currentUser.role == UserRole.coordinator)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFC7D2FE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.supervisor_account_rounded,
                    color: Color(0xFF4F46E5), size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Divisi Acara & Operasional: Menangani ${_allTasks.where((t) => (t.assignee ?? '').toLowerCase().contains('acara') || (t.assignee ?? '').toLowerCase().contains('naqib')).length} deliverables.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF312E81),
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kegiatan Organisasi (${_activities.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1B4B),
                  ),
                ),
                if (!canManage)
                  const Text(
                    'Wewenang kelola kegiatan dipegang oleh Project Director',
                    style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                  ),
              ],
            ),
            if (canManage)
              FilledButton.tonalIcon(
                onPressed: _createNewActivity,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Tambah'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEDE9FE),
                  foregroundColor: primaryPurple,
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_activities.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.event_note_outlined,
                    size: 48,
                    color: Color(0xFF9CA3AF),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    canManage
                        ? 'Belum ada kegiatan organisasi yang tercatat.\nTekan tombol "+ Kegiatan" untuk memulai.'
                        : 'Belum ada program kegiatan yang tercatat oleh Director.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
          )
        else
          ..._activities.map((activity) {
            final activityTasks =
                _allTasks.where((t) => t.activityId == activity.id).toList();
            return ActivityCard(
              activity: activity,
              tasks: activityTasks,
              onTap: () => _openActivityDetail(activity),
              onEdit: canManage ? () => _editActivity(activity) : null,
              onDelete: canManage ? () => _deleteActivity(activity) : null,
            );
          }),
        const SizedBox(height: 20),

        // Urgent Deliverables Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tugas Mendekati Deadline',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1B4B),
              ),
            ),
            FilterChip(
              avatar: Icon(
                _filterMyTasksOnly
                    ? Icons.person_rounded
                    : Icons.people_outline_rounded,
                size: 15,
                color: _filterMyTasksOnly ? Colors.white : primaryPurple,
              ),
              label: Text(
                _filterMyTasksOnly ? 'Tugas Saya' : 'Semua Tugas',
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
        if (urgentTasks.isEmpty)
          Card(
            elevation: 0,
            color: const Color(0xFFF5F3FF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE9D5FF)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _filterMyTasksOnly
                    ? 'Tidak ada tugas yang ditugaskan kepada Anda mendekati deadline saat ini.'
                    : 'Tidak ada tugas aktif yang mendekati deadline saat ini.',
                style:
                    const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
              ),
            ),
          )
        else
          ...urgentTasks.map(
            (task) => TaskTile(
              task: task,
              activityName: activityMap[task.activityId],
              blockedByNames: buildSchedule(_allTasks)
                  .blockersOf(task.id)
                  .map((id) => _allTasks
                      .firstWhere((t) => t.id == id,
                          orElse: () => task)
                      .title)
                  .toList(),
              onStatusChanged: (newStatus) async {
                final schedule = buildSchedule(_allTasks);
                if (newStatus != TaskStatus.notStarted &&
                    schedule.isBlocked(task.id)) {
                  final blockers = schedule
                      .blockersOf(task.id)
                      .map((id) => _allTasks
                          .firstWhere((t) => t.id == id,
                              orElse: () => task)
                          .title)
                      .join(', ');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Task masih terhambat. Selesaikan prasyarat berikut '
                        'lebih dulu: $blockers.',
                      ),
                    ),
                  );
                  return;
                }
                final updated = task.copyWith(
                  status: newStatus,
                  updatedAt: DateTime.now(),
                  completedAt: newStatus == TaskStatus.completed
                      ? DateTime.now()
                      : null,
                  clearCompletedAt: newStatus != TaskStatus.completed,
                );
                await widget.taskRepository.saveTask(updated);
                if (newStatus == TaskStatus.completed) {
                  await ReminderService().cancelTaskReminder(task.id);
                }
                _refreshData();
              },
              onTap: () {
                final parent = _activities
                    .where((a) => a.id == task.activityId)
                    .firstOrNull;
                if (parent != null) {
                  _openActivityDetail(parent);
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final titles = [
      'Dashboard Organisasi',
      'Riwayat Task Selesai',
      'Pengaturan & Profil',
    ];

    final canCreate = _currentUser.role.canManageActivities;
    const primaryPurple = Color(0xFF6D28D9);

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            tooltip: 'Ganti Role Demo (International Showcase)',
            onPressed: _showQuickSwitchRoleSheet,
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip:
                'Profil: ${_currentUser.name} (${_currentUser.role.shortLabel})',
            onPressed: () {
              setState(() => _currentIndex = 2);
            },
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0 && canCreate
          ? FloatingActionButton.extended(
              onPressed: _createNewActivity,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Kegiatan'),
              backgroundColor: primaryPurple,
              foregroundColor: Colors.white,
            )
          : null,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(),
          TaskHistoryScreen(
            activityRepository: widget.activityRepository,
            taskRepository: widget.taskRepository,
            onDataChanged: _refreshData,
          ),
          SettingsScreen(
            currentUser: _currentUser,
            authService: widget.authService,
            storageService: widget.storageService,
            cloudStore: widget.cloudStore,
            onDataChanged: _refreshData,
            onUserChanged: _updateCurrentUser,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Activity>>(
      valueListenable: widget.activityRepository.activitiesNotifier,
      builder: (context, activities, _) {
        return ValueListenableBuilder<List<TaskItem>>(
          valueListenable: widget.taskRepository.tasksNotifier,
          builder: (context, tasks, _) {
            _activities = activities;
            _allTasks = tasks;
            return _buildScaffold(context);
          },
        );
      },
    );
  }
}
