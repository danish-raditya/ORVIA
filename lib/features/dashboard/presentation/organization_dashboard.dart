import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../organization/data/organization_model.dart';

import '../../member/data/member_role.dart';
import '../../member/data/member_repository.dart';
import '../../member/data/organization_member.dart';

import '../../member/presentation/member_directory_screen.dart';

import '../../division/presentation/division_screen.dart';

import '../../activity/data/organization_activity.dart';
import '../../activity/data/activity_repository.dart';
import '../../activity/presentation/activity_screen.dart';

import '../../task/data/organization_task.dart';
import '../../task/data/task_repository.dart';
import '../../task/presentation/task_board_screen.dart';

import '../data/organization_insights.dart';

const _purple = Color(0xFF6D28D9);
const _green = Color(0xFF059669);
const _blue = Color(0xFF2563EB);
const _orange = Color(0xFFD97706);
const _red = Color(0xFFDC2626);

String formatOrviaDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  return '${date.day} ${months[date.month - 1]} '
      '${date.year}';
}

String formatOrviaTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '$hour:$minute';
}

class OrganizationDashboard extends StatefulWidget {
  final OrganizationModel organization;

  const OrganizationDashboard({
    super.key,
    required this.organization,
  });

  @override
  State<OrganizationDashboard> createState() => _OrganizationDashboardState();
}

class _OrganizationDashboardState extends State<OrganizationDashboard> {
  final _repository = MemberRepository();

  late final Stream<OrganizationMember?> _membership;

  @override
  void initState() {
    super.initState();

    _membership = _repository.watchMyMembership(
      widget.organization.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationMember?>(
      stream: _membership,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('ORVIA')),
            body: Center(
              child: Text(
                'Gagal memeriksa akses: ${snapshot.error}',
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

        final membership = snapshot.data;

        if (membership == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('ORVIA')),
            body: const Center(
              child: Text(
                'Kamu tidak memiliki akses organisasi.',
              ),
            ),
          );
        }

        return _OrganizationContent(
          key: ValueKey(
            '${membership.uid}-'
            '${membership.role.name}-'
            '${membership.divisionId}',
          ),
          organization: widget.organization,
          membership: membership,
        );
      },
    );
  }
}

class _MenuItem {
  final String id;
  final String label;
  final IconData icon;

  const _MenuItem(
    this.id,
    this.label,
    this.icon,
  );
}

class _OrganizationContent extends StatefulWidget {
  final OrganizationModel organization;
  final OrganizationMember membership;

  const _OrganizationContent({
    super.key,
    required this.organization,
    required this.membership,
  });

  @override
  State<_OrganizationContent> createState() => _OrganizationContentState();
}

class _OrganizationContentState extends State<_OrganizationContent> {
  final _taskRepository = TaskRepository();
  final _activityRepository = ActivityRepository();

  late final Stream<List<OrganizationTask>> _tasks;
  late final Stream<List<OrganizationActivity>> _activities;

  Timer? _timer;

  String _page = 'home';
  bool _darkMode = false;

  DateTime _selectedDate = DateTime.now();

  String get orgId => widget.organization.id;

  bool get isAdmin => widget.membership.role == MemberRole.admin;

  bool get isCoordinator => widget.membership.role == MemberRole.coordinator;

  String get roleLabel => widget.membership.roleLabel;

  DocumentReference<Map<String, dynamic>> get _organizationRef =>
      FirebaseFirestore.instance.collection('organizations').doc(orgId);

  List<_MenuItem> get _menus => [
        const _MenuItem(
          'home',
          'Ringkasan',
          Icons.dashboard_outlined,
        ),
        if (isAdmin)
          const _MenuItem(
            'members',
            'Anggota',
            Icons.groups_outlined,
          ),
        const _MenuItem(
          'divisions',
          'Divisi',
          Icons.account_tree_outlined,
        ),
        const _MenuItem(
          'activities',
          'Kegiatan',
          Icons.event_note_outlined,
        ),
        _MenuItem(
          'tasks',
          isAdmin
              ? 'Tugas'
              : isCoordinator
                  ? 'Tugas Divisi'
                  : 'Tugas Saya',
          Icons.assignment_outlined,
        ),
        const _MenuItem(
          'calendar',
          'Kalender',
          Icons.calendar_month_outlined,
        ),
        const _MenuItem(
          'statistics',
          'Statistik',
          Icons.bar_chart_rounded,
        ),
        const _MenuItem(
          'notifications',
          'Notifikasi',
          Icons.notifications_outlined,
        ),
        const _MenuItem(
          'settings',
          'Pengaturan',
          Icons.settings_outlined,
        ),
      ];

  @override
  void initState() {
    super.initState();

    _tasks = _taskRepository.watchTasks(
      organizationId: orgId,
      role: widget.membership.role,
      divisionId: widget.membership.divisionId,
    );

    _activities = _activityRepository.watchActivities(
      organizationId: orgId,
      role: widget.membership.role,
      divisionId: widget.membership.divisionId,
    );

    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _notify(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _navigate(String page) {
    Widget? destination;

    switch (page) {
      case 'members':
        if (isAdmin) {
          destination = MemberDirectoryScreen(
            organizationId: orgId,
            organizationName: widget.organization.name,
          );
        }
        break;

      case 'divisions':
        destination = DivisionScreen(
          organizationId: orgId,
          organizationName: widget.organization.name,
        );
        break;

      case 'activities':
        destination = ActivityScreen(
          organizationId: orgId,
          organizationName: widget.organization.name,
        );
        break;

      case 'tasks':
        destination = TaskBoardScreen(
          organizationId: orgId,
        );
        break;
    }

    if (destination != null) {
      final screen = destination;

      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => screen,
        ),
      );
      return;
    }

    if (_menus.any((menu) => menu.id == page)) {
      setState(() => _page = page);
    }
  }

  Widget _card(
    BuildContext context,
    Widget child,
  ) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    );
  }

  Widget _heading(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  Widget _hero(OrganizationInsights insights) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF241044),
            Color(0xFF6D28D9),
            Color(0xFF8B5CF6),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            roleLabel.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFFDDD6FE),
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            widget.organization.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'PROGRES PENYELESAIAN TUGAS',
            style: TextStyle(
              color: Color(0xFFDDD6FE),
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${insights.completionPercentage}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: insights.completionRate,
              minHeight: 9,
              backgroundColor: Colors.white24,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${insights.completedTasks} dari '
            '${insights.totalTasks} tugas selesai',
            style: const TextStyle(
              color: Color(0xFFEDE9FE),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    int value,
    IconData icon,
    Color color,
  ) {
    return _card(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(25),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 18),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _metrics(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    final cards = [
      _metric(
        context,
        'Total Tugas',
        insights.totalTasks,
        Icons.assignment_outlined,
        _purple,
      ),
      _metric(
        context,
        'Tugas Aktif',
        insights.activeTasks,
        Icons.pending_actions,
        _blue,
      ),
      _metric(
        context,
        'Tugas Selesai',
        insights.completedTasks,
        Icons.check_circle_outline,
        _green,
      ),
      _metric(
        context,
        'Terlambat',
        insights.overdueTasks,
        Icons.warning_amber_rounded,
        _red,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 850
            ? 4
            : constraints.maxWidth >= 340
                ? 2
                : 1;

        final width = (constraints.maxWidth - (columns - 1) * 14) / columns;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final card in cards)
              SizedBox(
                width: width,
                child: card,
              ),
          ],
        );
      },
    );
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.high:
        return _red;

      case TaskPriority.medium:
        return _orange;

      case TaskPriority.low:
        return _green;
    }
  }

  Widget _taskTile(
    OrganizationTask task, {
    int? score,
  }) {
    final color = _priorityColor(task.priority);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withAlpha(20),
        child: Icon(
          task.isCompleted ? Icons.check : Icons.assignment_outlined,
          color: color,
        ),
      ),
      title: Text(
        task.title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        '${task.priority.label} • '
        '${task.deadline == null ? 'Tanpa tenggat' : formatOrviaDate(task.deadline!)}'
        '${score == null ? '' : ' • Skor $score'}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _navigate('tasks'),
    );
  }

  Widget _activityTile(
    OrganizationActivity activity,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: _purple.withAlpha(20),
        child: const Icon(
          Icons.event,
          color: _purple,
        ),
      ),
      title: Text(activity.name),
      subtitle: Text(
        '${formatOrviaDate(activity.startAt)} • '
        '${formatOrviaTime(activity.startAt)} – '
        '${formatOrviaTime(activity.endAt)}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _navigate('activities'),
    );
  }

  Widget _home(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Ringkasan Organisasi',
          'Pantau pekerjaan dan kegiatan tim.',
        ),
        const SizedBox(height: 24),
        _hero(insights),
        const SizedBox(height: 20),
        _metrics(context, insights),
        const SizedBox(height: 28),
        const Text(
          'Akses Cepat',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final menu in _menus.where(
              (menu) => menu.id != 'home' && menu.id != 'settings',
            ))
              ActionChip(
                avatar: Icon(
                  menu.icon,
                  size: 18,
                  color: _purple,
                ),
                label: Text(menu.label),
                onPressed: () => _navigate(menu.id),
              ),
          ],
        ),
        const SizedBox(height: 26),
        _card(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rekomendasi Pekerjaan',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              if (insights.recommendedTasks.isEmpty)
                const Text(
                  'Tidak ada pekerjaan yang perlu '
                  'diselesaikan.',
                )
              else
                for (final task in insights.recommendedTasks.take(5))
                  _taskTile(
                    task,
                    score: insights.priorityScore(task).round(),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _card(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Agenda Terdekat',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              if (insights.upcomingAgenda.isEmpty)
                const Text(
                  'Belum ada agenda mendatang.',
                )
              else
                for (final activity in insights.upcomingAgenda.take(5))
                  _activityTile(activity),
            ],
          ),
        ),
      ],
    );
  }

  bool _sameDate(
    DateTime first,
    DateTime second,
  ) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  Widget _calendar(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    final dateStart = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    final dateEnd = DateTime(
      dateStart.year,
      dateStart.month,
      dateStart.day + 1,
    );

    final dailyActivities = insights.activities.where((activity) {
      return activity.startAt.isBefore(dateEnd) &&
          activity.endAt.isAfter(dateStart);
    }).toList();

    final dailyTasks = insights.tasks.where((task) {
      final deadline = task.deadline;

      return deadline != null && _sameDate(deadline, _selectedDate);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Kalender Organisasi',
          'Kegiatan dan tenggat pekerjaan.',
        ),
        const SizedBox(height: 24),
        _card(
          context,
          Column(
            children: [
              CalendarDatePicker(
                initialDate: _selectedDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                onDateChanged: (date) {
                  setState(() => _selectedDate = date);
                },
              ),
              const Divider(),
              Text(
                formatOrviaDate(_selectedDate),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (dailyActivities.isEmpty && dailyTasks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada agenda pada tanggal ini.',
                  ),
                ),
              for (final activity in dailyActivities) _activityTile(activity),
              for (final task in dailyTasks) _taskTile(task),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Pemeriksaan Bentrok Jadwal',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        _card(
          context,
          Column(
            children: [
              if (insights.scheduleConflicts.isEmpty)
                const ListTile(
                  leading: Icon(
                    Icons.check_circle_outline,
                    color: _green,
                  ),
                  title: Text(
                    'Tidak ada bentrok terdeteksi '
                    'pada agenda yang dapat diakses.',
                  ),
                )
              else
                for (final conflict in insights.scheduleConflicts)
                  ListTile(
                    leading: const Icon(
                      Icons.warning_amber_rounded,
                      color: _orange,
                    ),
                    title: Text(conflict),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _weeklyChart(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    final values = insights.weeklyCompletion;

    int maximum = 1;

    for (final value in values) {
      if (value > maximum) maximum = value;
    }

    final now = DateTime.now();

    return _card(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Penyelesaian 7 Hari Terakhir',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(
            height: 200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < values.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${values[i]}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height:
                                values[i] == 0 ? 3 : 140 * values[i] / maximum,
                            decoration: BoxDecoration(
                              color: i == 6 ? _purple : _purple.withAlpha(95),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${DateTime(
                              now.year,
                              now.month,
                              now.day - (6 - i),
                            ).day}',
                            style: const TextStyle(
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Jumlah tugas yang selesai setiap hari.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _progressRow(
    String label,
    int count,
    int total,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text('$count'),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: total == 0 ? 0 : count / total,
            minHeight: 8,
            color: color,
            borderRadius: BorderRadius.circular(10),
          ),
        ],
      ),
    );
  }

  Widget _statistics(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Statistik Produktivitas',
          'Evaluasi berdasarkan data pekerjaan aktual.',
        ),
        const SizedBox(height: 24),
        _hero(insights),
        const SizedBox(height: 20),
        _metrics(context, insights),
        const SizedBox(height: 20),
        _weeklyChart(context, insights),
        const SizedBox(height: 20),
        _card(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Distribusi Status Tugas',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              _progressRow(
                'Belum Dikerjakan',
                insights.pendingTasks,
                insights.totalTasks,
                _orange,
              ),
              _progressRow(
                'Sedang Dikerjakan',
                insights.inProgressTasks,
                insights.totalTasks,
                _blue,
              ),
              _progressRow(
                'Selesai',
                insights.completedTasks,
                insights.totalTasks,
                _green,
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.timer_outlined,
                  color: _green,
                ),
                title: const Text(
                  'Penyelesaian Tepat Waktu',
                ),
                trailing: Text(
                  insights.onTimeRate == null
                      ? 'Belum ada data'
                      : '${(insights.onTimeRate! * 100).round()}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _notifications(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    final now = DateTime.now();

    final approachingTasks = insights.tasks.where(
      (task) {
        final deadline = task.deadline;

        return !task.isCompleted &&
            deadline != null &&
            deadline.isBefore(
              now.add(const Duration(days: 1)),
            );
      },
    ).toList();

    final approachingActivities = insights.upcomingAgenda.where((activity) {
      return activity.startAt.isBefore(
        now.add(const Duration(days: 1)),
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Notifikasi',
          'Pengingat pekerjaan dan agenda terdekat.',
        ),
        const SizedBox(height: 24),
        _card(
          context,
          Column(
            children: [
              if (approachingTasks.isEmpty &&
                  approachingActivities.isEmpty &&
                  insights.scheduleConflicts.isEmpty)
                const ListTile(
                  leading: Icon(
                    Icons.notifications_none,
                    size: 32,
                  ),
                  title: Text(
                    'Tidak ada pengingat saat ini.',
                  ),
                ),
              for (final task in approachingTasks)
                ListTile(
                  leading: Icon(
                    Icons.notifications_active_outlined,
                    color: task.isOverdue ? _red : _orange,
                  ),
                  title: Text(task.title),
                  subtitle: Text(
                    task.isOverdue
                        ? 'Tugas melewati tenggat waktu.'
                        : 'Tenggat dalam 24 jam.',
                  ),
                  onTap: () => _navigate('tasks'),
                ),
              for (final activity in approachingActivities)
                ListTile(
                  leading: const Icon(
                    Icons.event_available,
                    color: _blue,
                  ),
                  title: Text(activity.name),
                  subtitle: Text(
                    'Agenda: '
                    '${formatOrviaTime(activity.startAt)}',
                  ),
                  onTap: () => _navigate('activities'),
                ),
              for (final conflict in insights.scheduleConflicts)
                ListTile(
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: _orange,
                  ),
                  title: Text(conflict),
                  subtitle: const Text(
                    'Jadwal kegiatan beririsan.',
                  ),
                  onTap: () => _navigate('calendar'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Pengingat diperbarui saat halaman aktif.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _editOrganization() async {
    if (!isAdmin) return;

    try {
      final snapshot = await _organizationRef.get();

      final data = snapshot.data();

      if (data == null || !mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _OrganizationSettingsForm(
          reference: _organizationRef,
          name: data['name'] as String? ?? '',
          description: data['description'] as String? ?? '',
        ),
      );
    } catch (error) {
      _notify('Gagal memuat pengaturan: $error');
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari ORVIA?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).popUntil(
        (route) => route.isFirst,
      );
    } catch (error) {
      _notify('Gagal keluar: $error');
    }
  }

  Widget _settings(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Pengaturan',
          'Sesuaikan tampilan dan organisasi.',
        ),
        const SizedBox(height: 24),
        _card(
          context,
          Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: _purple,
                ),
                title: const Text('Jabatan'),
                subtitle: Text(roleLabel),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(
                  Icons.dark_mode_outlined,
                ),
                title: const Text('Mode Gelap'),
                subtitle: const Text(
                  'Tema dashboard organisasi',
                ),
                value: _darkMode,
                onChanged: (value) {
                  setState(() => _darkMode = value);
                },
              ),
              if (isAdmin) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.edit_outlined,
                  ),
                  title: const Text(
                    'Edit Informasi Organisasi',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: _editOrganization,
                ),
              ],
              const Divider(),
              ListTile(
                leading: const Icon(
                  Icons.logout,
                  color: _red,
                ),
                title: const Text(
                  'Keluar dari Akun',
                ),
                onTap: _signOut,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _navigation(
    BuildContext context, {
    required bool drawer,
  }) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'orvia.',
                  style: TextStyle(
                    color: _purple,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 22),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: _organizationRef.snapshots(),
                  builder: (context, snapshot) {
                    final data = snapshot.data?.data();

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFEDE9FE),
                        child: Icon(
                          Icons.apartment,
                          color: _purple,
                        ),
                      ),
                      title: Text(
                        data?['name'] as String? ?? widget.organization.name,
                      ),
                      subtitle: Text(roleLabel),
                    );
                  },
                ),
                const Divider(height: 35),
                const Text(
                  'MENU ORGANISASI',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                for (final menu in _menus)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: ListTile(
                      selected: _page == menu.id,
                      selectedColor: _purple,
                      selectedTileColor: _purple.withAlpha(20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(menu.icon),
                      title: Text(
                        menu.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        if (drawer) {
                          Navigator.pop(context);
                        }

                        _navigate(menu.id);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.arrow_back),
            title: const Text('Kembali'),
            onTap: () {
              if (drawer) Navigator.pop(context);
              Navigator.of(this.context).maybePop();
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _pageContent(
    BuildContext context,
    OrganizationInsights insights,
  ) {
    switch (_page) {
      case 'calendar':
        return _calendar(context, insights);

      case 'statistics':
        return _statistics(context, insights);

      case 'notifications':
        return _notifications(context, insights);

      case 'settings':
        return _settings(context);

      default:
        return _home(context, insights);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _darkMode ? Brightness.dark : Brightness.light;

    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _purple,
        brightness: brightness,
      ),
      scaffoldBackgroundColor:
          _darkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
    );

    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          final desktop = MediaQuery.sizeOf(context).width >= 950;

          return Scaffold(
            appBar: AppBar(
              title: Text(
                _menus
                    .firstWhere(
                      (menu) => menu.id == _page,
                    )
                    .label,
              ),
              actions: [
                IconButton(
                  tooltip: 'Notifikasi',
                  icon: const Icon(
                    Icons.notifications_outlined,
                  ),
                  onPressed: () => _navigate('notifications'),
                ),
                IconButton(
                  tooltip: 'Ubah tema',
                  icon: Icon(
                    _darkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: () {
                    setState(
                      () => _darkMode = !_darkMode,
                    );
                  },
                ),
                const SizedBox(width: 10),
              ],
            ),
            drawer: desktop
                ? null
                : Drawer(
                    child: _navigation(
                      context,
                      drawer: true,
                    ),
                  ),
            body: Row(
              children: [
                if (desktop)
                  Container(
                    width: 250,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border(
                        right: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    child: _navigation(
                      context,
                      drawer: false,
                    ),
                  ),
                Expanded(
                  child: _page == 'settings'
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: _settings(context),
                        )
                      : StreamBuilder<List<OrganizationTask>>(
                          stream: _tasks,
                          builder: (context, taskSnapshot) {
                            return StreamBuilder<List<OrganizationActivity>>(
                              stream: _activities,
                              builder: (
                                context,
                                activitySnapshot,
                              ) {
                                if (taskSnapshot.hasError ||
                                    activitySnapshot.hasError) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Text(
                                        'Gagal memuat data.\n'
                                        '${taskSnapshot.error ?? activitySnapshot.error}',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  );
                                }

                                if (taskSnapshot.connectionState ==
                                        ConnectionState.waiting ||
                                    activitySnapshot.connectionState ==
                                        ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }

                                final insights = OrganizationInsights(
                                  tasks: taskSnapshot.data ?? [],
                                  activities: activitySnapshot.data ?? [],
                                );

                                return Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1200,
                                    ),
                                    child: ListView(
                                      key: PageStorageKey(
                                        _page,
                                      ),
                                      padding: const EdgeInsets.all(24),
                                      children: [
                                        _pageContent(
                                          context,
                                          insights,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OrganizationSettingsForm extends StatefulWidget {
  final DocumentReference<Map<String, dynamic>> reference;

  final String name;
  final String description;

  const _OrganizationSettingsForm({
    required this.reference,
    required this.name,
    required this.description,
  });

  @override
  State<_OrganizationSettingsForm> createState() =>
      _OrganizationSettingsFormState();
}

class _OrganizationSettingsFormState extends State<_OrganizationSettingsForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(
      text: widget.name,
    );

    _description = TextEditingController(
      text: widget.description,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    final name = _name.text.trim();
    final description = _description.text.trim();

    if (name.length < 3 || name.length > 100) {
      setState(() {
        _error = 'Nama harus 3–100 karakter.';
      });
      return;
    }

    if (description.length > 500) {
      setState(() {
        _error = 'Deskripsi maksimal 500 karakter.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.reference.update({
        'name': name,
        'description': description,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Gagal menyimpan: $error';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text(
          'Edit Informasi Organisasi',
        ),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _name,
                  enabled: !_saving,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Nama Organisasi',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _description,
                  enabled: !_saving,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                  ),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: _red,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving ? 'Menyimpan...' : 'Simpan',
            ),
          ),
        ],
      ),
    );
  }
}
