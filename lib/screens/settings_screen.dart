import 'package:flutter/material.dart';
import '../data/activity_repository.dart';
import '../data/cloud_data_store.dart';
import '../data/local_storage_service.dart';
import '../data/task_repository.dart';
import '../models/sync_conflict.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/reminder_service.dart';
import 'login_screen.dart';
import 'sync_conflict_screen.dart';

class SettingsScreen extends StatefulWidget {
  final User currentUser;
  final AuthService authService;
  final LocalStorageService storageService;
  final CloudDataStore? cloudStore;
  final VoidCallback onDataChanged;
  final ValueChanged<User> onUserChanged;

  const SettingsScreen({
    super.key,
    required this.currentUser,
    required this.authService,
    required this.storageService,
    this.cloudStore,
    required this.onDataChanged,
    required this.onUserChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _reminderEnabled;
  late User _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.currentUser;
    _reminderEnabled = widget.storageService.isReminderEnabled();
  }

  Future<void> _toggleReminder(bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.storageService.setReminderEnabled(value);
    if (value) {
      await ReminderService().requestPermissions();
    }
    if (!mounted) return;
    setState(() {
      _reminderEnabled = value;
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Pengingat deadline lokal diaktifkan.'
              : 'Pengingat deadline lokal dinonaktifkan.',
        ),
      ),
    );
  }

  Future<void> _reloadDemoData() async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.storageService.loadDemoData();
    widget.onDataChanged();
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Data contoh kepanitiaan berhasil dimuat ulang!'),
      ),
    );
  }

  Future<void> _clearAllData() async {
    final messenger = ScaffoldMessenger.of(context);

    if (!_currentUser.role.canResetData) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.gpp_bad_rounded, color: Colors.red, size: 40),
          title: const Text('Otoritas Ditolak (PoLP)'),
          content: Text(
            'Berdasarkan standar Principle of Least Privilege (PoLP), operasi reset database ini dibatasi khusus untuk "Project Director / Ketua".\n\n'
            'Role Anda saat ini: "${_currentUser.role.internationalLabel}".',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6D28D9),
              ),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kosongkan Semua Data?'),
        content: const Text(
          'Seluruh kegiatan, deliverables, dan task lokal akan dihapus dari penyimpanan perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.storageService.clearAllData();
      widget.onDataChanged();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Seluruh data lokal telah dikosongkan.')),
      );
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text(
            'Apakah Anda yakin ingin keluar dari sesi kepanitiaan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6D28D9)),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.authService.logout();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            authService: widget.authService,
            storageService: widget.storageService,
            activityRepository:
                widget.cloudStore ?? ActivityRepository(widget.storageService),
            taskRepository:
                widget.cloudStore ?? TaskRepository(widget.storageService),
            cloudStore: widget.cloudStore,
          ),
        ),
        (route) => false,
      );
    }
  }

  void _showQuickSwitchRoleDialog() {
    const primaryPurple = Color(0xFF6D28D9);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
                      color: primaryPurple),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Beralih Akun & Hak Akses Role',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Ganti role untuk mendemonstrasikan pembatasan fitur (RBAC) secara instan:',
              style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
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
                    color: isCurrent ? primaryPurple : const Color(0xFFE9D5FF),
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
                    ),
                  ),
                  subtitle: Text(
                    '${role.label} (${role.internationalLabel})',
                    style: TextStyle(fontSize: 12, color: role.color),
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
                            setState(() {
                              _currentUser = acc.user;
                            });
                            widget.onUserChanged(acc.user);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Beralih ke akun "${acc.user.name}" (${role.label})',
                                ),
                              ),
                            );
                          },
                          child: const Text('Pilih'),
                        ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = _currentUser.role;
    final canReset = role.canResetData;
    const primaryPurple = Color(0xFF6D28D9);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Sesi Akun Aktif Card dengan tema ungu
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE9D5FF), width: 1.2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: role.color.withValues(alpha: 0.15),
                      child: Icon(role.icon, color: role.color, size: 32),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentUser.name,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E1B4B),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_currentUser.division} (NIM: ${_currentUser.nim})',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: role.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: role.color.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '${role.label} • ${role.internationalLabel}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: role.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFDDD6FE)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.security_rounded,
                          size: 18, color: primaryPurple),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          role.description,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF4C1D95),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _showQuickSwitchRoleDialog,
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Ganti Role Demo'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryPurple,
                          side: const BorderSide(color: Color(0xFFC084FC)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _handleLogout,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Keluar'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade50,
                          foregroundColor: Colors.red.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Pengaturan Notifikasi
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE9D5FF)),
          ),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined,
                    color: primaryPurple),
                title: const Text('Aktifkan Reminder Deadline'),
                subtitle: const Text(
                  'Jadwalkan notifikasi lokal otomatis untuk task yang memiliki deadline.',
                ),
                value: _reminderEnabled,
                onChanged: _toggleReminder,
              ),
              const Divider(height: 1, color: Color(0xFFF3E8FF)),
              ListTile(
                leading: const Icon(Icons.notification_important_outlined,
                    color: primaryPurple),
                title: const Text('Simulasi / Uji Notifikasi Lokal'),
                subtitle: const Text(
                  'Kirim contoh notifikasi sekarang untuk menguji izin perangkat.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await ReminderService().requestPermissions();
                  await ReminderService().showTestNotification();
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Notifikasi uji coba dikirim! Periksa panel notifikasi perangkat Anda.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Data & Pengujian
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE9D5FF)),
          ),
          child: Column(
            children: [
              ListTile(
                leading:
                    const Icon(Icons.dataset_outlined, color: primaryPurple),
                title: const Text('Muat Data Contoh (Mode Demo)'),
                subtitle: const Text(
                  'Isi aplikasi dengan contoh kegiatan & task kepanitiaan untuk demonstrasi.',
                ),
                onTap: _reloadDemoData,
              ),
              const Divider(height: 1, color: Color(0xFFF3E8FF)),
              ListTile(
                leading: Icon(
                  Icons.delete_sweep_outlined,
                  color: canReset ? Colors.red.shade700 : Colors.grey,
                ),
                title: Text(
                  'Kosongkan Seluruh Data Lokal',
                  style: TextStyle(
                    color: canReset ? Colors.red.shade700 : Colors.grey,
                  ),
                ),
                subtitle: Text(
                  canReset
                      ? 'Uji kondisi tampilan kosong (0% progres) sesuai skenario pengujian.'
                      : 'Hanya dapat dilakukan oleh role Project Director / Ketua.',
                ),
                onTap: _clearAllData,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (widget.cloudStore != null) ...[
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE9D5FF)),
            ),
            child: ValueListenableBuilder<List<SyncConflict>>(
              valueListenable: widget.cloudStore!.conflictsNotifier,
              builder: (context, conflicts, _) {
                return ListTile(
                  leading: const Icon(Icons.sync_problem_rounded,
                      color: primaryPurple),
                  title: const Text('Riwayat Konflik Sinkronisasi'),
                  subtitle: Text(
                    conflicts.isEmpty
                        ? 'Belum ada konflik tulis antar-perangkat.'
                        : '${conflicts.length} konflik diselesaikan otomatis '
                            '(last-writer digabung per field).',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SyncConflictScreen(cloudStore: widget.cloudStore!),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Tentang Aplikasi & Pengembang
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F3FF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDDD6FE)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tentang Aplikasi (International Showcase)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  color: Color(0xFF1E1B4B),
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Aplikasi Manajemen Kegiatan Organisasi Mahasiswa Berbasis Flutter dengan Arsitektur Role-Based Access Control (RBAC), Task Management, Real-time Offline Reminder, dan Progress Tracking.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF4B5563)),
              ),
              SizedBox(height: 10),
              Text(
                'Disusun Oleh Tim Pengembang:\n'
                '• Ahmad Danish Raditya (240605110217) - Project Director / Admin\n'
                '• Ahmad Naqib Asy-Syibly (240605110256) - Division Lead / Koordinator\n'
                '• Faizul Huda (220605110101) - Field Contributor / Staff\n\n'
                'Jurusan Teknik Informatika\n'
                'UIN Maulana Malik Ibrahim Malang',
                style: TextStyle(fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
