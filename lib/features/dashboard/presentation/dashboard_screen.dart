import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../organization/presentation/workspace_screen.dart';
import '../../profile/data/user_model.dart';
import '../../profile/presentation/user_identity_screen.dart';
import '../../task/presentation/task_workspace_screen.dart';

class DashboardScreen extends StatefulWidget {
  final UserModel user;

  const DashboardScreen({
    super.key,
    required this.user,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  bool _isSigningOut = false;

  late Stream<QuerySnapshot<Map<String, dynamic>>> _organizationStream;

  static const _primary = Color(0xFF6D28D9);
  static const _primaryLight = Color(0xFFEDE9FE);
  static const _background = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textSecondary = Color(0xFF64748B);

  UserModel get user => widget.user;

  String get _firstName {
    final name = user.fullName.trim();

    if (name.isEmpty) return 'Pengguna';

    return name.split(RegExp(r'\s+')).first;
  }

  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';

    return 'Selamat malam';
  }

  String get _today {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final now = DateTime.now();

    return '${days[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]} '
        '${now.year}';
  }

  @override
  void initState() {
    super.initState();
    _initializeStream();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.user.uid != widget.user.uid) {
      _selectedIndex = 0;
      _initializeStream();
    }
  }

  void _initializeStream() {
    _organizationStream = FirebaseFirestore.instance
        .collection('memberships')
        .doc(user.uid)
        .collection('organizations')
        .snapshots();
  }

  void _navigate(int index) {
    setState(() => _selectedIndex = index);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;

    setState(() => _isSigningOut = true);

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      _showMessage('Gagal keluar dari akun.');
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu dapat masuk kembali kapan saja '
          'menggunakan akun yang sama.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _signOut();
    }
  }

  void _openIdentity() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const UserIdentityScreen(),
      ),
    );
  }

  // ==================================================
  // KOMPONEN UTAMA
  // ==================================================

  Widget _avatar({double radius = 24}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: _primaryLight,
      child: Text(
        user.initials,
        style: TextStyle(
          color: _primary,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        color: _textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _surface({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(22),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  // ==================================================
  // HEADER BERANDA
  // ==================================================

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'orvia.',
                style: TextStyle(
                  color: _primary,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                _today,
                style: const TextStyle(
                  color: _textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$_greeting, $_firstName!',
                style: const TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Kelola organisasi dan pekerjaanmu.',
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          tooltip: 'Profil Saya',
          onPressed: () => _navigate(3),
          icon: _avatar(),
        ),
      ],
    );
  }

  // ==================================================
  // KARTU UTAMA
  // ==================================================

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF241044),
            Color(0xFF6D28D9),
            Color(0xFF8B5CF6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -45,
            top: -50,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(15),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -65,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(32),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.dashboard_customize_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Satu Tim.\nSatu Tujuan.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Atur kegiatan, bagikan tugas, '
                  'dan wujudkan tujuan bersama.',
                  style: TextStyle(
                    color: Color(0xFFEDE9FE),
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 26),
                FilledButton.icon(
                  onPressed: () => _navigate(1),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 19,
                  ),
                  label: const Text(
                    'Buka Organisasi',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // KARTU AKSES CEPAT
  // ==================================================

  Widget _quickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: color.withAlpha(22),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 25,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: _textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              Icon(
                Icons.arrow_forward_rounded,
                color: color,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 850
            ? 4
            : width >= 320
                ? 2
                : 1;

        const spacing = 14.0;

        final itemWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.apartment_rounded,
                title: 'Organisasi',
                subtitle: 'Kelola tim dan kegiatan.',
                color: _primary,
                onTap: () => _navigate(1),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.task_alt_rounded,
                title: 'Tugas Saya',
                subtitle: 'Pantau pekerjaanmu.',
                color: const Color(0xFF2563EB),
                onTap: () => _navigate(2),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.badge_outlined,
                title: 'Identitas',
                subtitle: 'Lihat ID pengguna.',
                color: const Color(0xFF059669),
                onTap: _openIdentity,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.person_outline_rounded,
                title: 'Profil',
                subtitle: 'Informasi akunmu.',
                color: const Color(0xFFD97706),
                onTap: () => _navigate(3),
              ),
            ),
          ],
        );
      },
    );
  }

  // ==================================================
  // RINGKASAN ORGANISASI REAL-TIME
  // ==================================================

  Widget _buildOrganizationSummary() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _organizationStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _surface(
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: _textSecondary,
                  size: 40,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Ringkasan organisasi tidak dapat dimuat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(_initializeStream);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat Ulang'),
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _surface(
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        final count = snapshot.data?.docs.length ?? 0;

        return _surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: _primaryLight,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: _primary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                        const Text(
                          'Organisasi Terhubung',
                          style: TextStyle(
                            color: _textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              Text(
                count == 0
                    ? 'Kamu belum tergabung dalam '
                        'organisasi.'
                    : 'Buka organisasi untuk mengelola '
                        'anggota, divisi, kegiatan, '
                        'dan tugas.',
                style: const TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _navigate(1),
                  icon: Icon(
                    count == 0 ? Icons.add : Icons.arrow_forward_rounded,
                  ),
                  label: Text(
                    count == 0 ? 'Buat Organisasi' : 'Lihat Organisasi',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================================================
  // HALAMAN BERANDA
  // ==================================================

  Widget _buildHome() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 1200,
        ),
        child: ListView(
          key: const PageStorageKey('beranda'),
          padding: const EdgeInsets.fromLTRB(
            24,
            24,
            24,
            40,
          ),
          children: [
            _buildHeader(),
            const SizedBox(height: 28),
            _buildHeroCard(),
            const SizedBox(height: 32),
            _sectionTitle('Ringkasan'),
            const SizedBox(height: 6),
            const Text(
              'Informasi organisasi yang terhubung.',
              style: TextStyle(
                color: _textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            _buildOrganizationSummary(),
            const SizedBox(height: 30),
            _sectionTitle('Akses Cepat'),
            const SizedBox(height: 6),
            const Text(
              'Buka fitur yang kamu butuhkan.',
              style: TextStyle(
                color: _textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            _buildQuickActions(),
            const SizedBox(height: 30),
            _surface(
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: _primary,
                    size: 26,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mulai Hari yang Produktif',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Periksa tugas yang belum selesai '
                          'dan prioritaskan pekerjaan '
                          'dengan tenggat terdekat.',
                          style: TextStyle(
                            color: _textSecondary,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================================================
  // HALAMAN ORGANISASI DAN TUGAS
  // ==================================================

  Widget _buildWorkspace() {
    return const WorkspaceScreen();
  }

  Widget _buildTasks() {
    return const TaskWorkspaceScreen();
  }

  // ==================================================
  // HALAMAN PROFIL
  // ==================================================

  Widget _profileItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return ListTile(
      leading: Icon(icon, color: _primary),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: _textSecondary,
        ),
      ),
      subtitle: Text(
        value.isEmpty ? 'Belum diisi' : value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: _textPrimary,
        ),
      ),
    );
  }

  Widget _buildProfile() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 650,
        ),
        child: ListView(
          key: const PageStorageKey('profil'),
          padding: const EdgeInsets.all(24),
          children: [
            _sectionTitle('Profil Saya'),
            const SizedBox(height: 8),
            const Text(
              'Informasi dan identitas akun ORVIA.',
              style: TextStyle(
                color: _textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            _surface(
              child: Column(
                children: [
                  _avatar(radius: 46),
                  const SizedBox(height: 18),
                  Text(
                    user.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Pengguna ORVIA',
                      style: TextStyle(
                        color: _primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            _sectionTitle('Informasi Pribadi'),
            const SizedBox(height: 14),
            _surface(
              padding: const EdgeInsets.symmetric(
                vertical: 10,
              ),
              child: Column(
                children: [
                  _profileItem(
                    icon: Icons.person_outline,
                    label: 'Nama Lengkap',
                    value: user.fullName,
                  ),
                  const Divider(height: 1),
                  _profileItem(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: user.email,
                  ),
                  const Divider(height: 1),
                  _profileItem(
                    icon: Icons.badge_outlined,
                    label: 'NIM',
                    value: user.nim,
                  ),
                  const Divider(height: 1),
                  _profileItem(
                    icon: Icons.school_outlined,
                    label: 'Institusi',
                    value: user.institution,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            _sectionTitle('Identitas dan Akun'),
            const SizedBox(height: 14),

            // IDENTITAS SAYA BERADA DI SINI
            // BUKAN DI DALAM HEADER BERANDA

            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(
                  color: _border,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(18),
                leading: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _primaryLight,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.badge_outlined,
                    color: _primary,
                  ),
                ),
                title: const Text(
                  'Identitas Saya',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Lihat dan salin ID pengguna.',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                ),
                onTap: _openIdentity,
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              height: 54,
              child: OutlinedButton.icon(
                onPressed: _isSigningOut ? null : _confirmSignOut,
                icon: const Icon(
                  Icons.logout_rounded,
                ),
                label: Text(
                  _isSigningOut ? 'Sedang keluar...' : 'Keluar dari Akun',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(
                    color: Color(0xFFFECACA),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'ORVIA — Sistem Manajemen Organisasi',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================================================
  // SIDEBAR DESKTOP
  // ==================================================

  Widget _sidebarItem({
    required int index,
    required String title,
    required IconData icon,
  }) {
    final active = _selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: active ? _primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => _navigate(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: active ? _primary : _textSecondary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: active ? _primary : _textSecondary,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (active)
                  const Icon(
                    Icons.chevron_right,
                    size: 17,
                    color: _primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 245,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: _border),
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 10),
                const Text(
                  'orvia.',
                  style: TextStyle(
                    fontSize: 35,
                    color: _primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Manajemen Organisasi',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'MENU UTAMA',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                _sidebarItem(
                  index: 0,
                  title: 'Beranda',
                  icon: Icons.dashboard_outlined,
                ),
                _sidebarItem(
                  index: 1,
                  title: 'Organisasi',
                  icon: Icons.apartment_outlined,
                ),
                _sidebarItem(
                  index: 2,
                  title: 'Tugas',
                  icon: Icons.assignment_outlined,
                ),
                _sidebarItem(
                  index: 3,
                  title: 'Profil',
                  icon: Icons.person_outline,
                ),
                const Divider(height: 36),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.badge_outlined,
                    color: _textSecondary,
                  ),
                  title: const Text(
                    'Identitas Saya',
                    style: TextStyle(fontSize: 13),
                  ),
                  onTap: _openIdentity,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                _avatar(radius: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Akun ORVIA',
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: _isSigningOut ? null : _confirmSignOut,
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: _textSecondary,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // NAVIGASI HP
  // ==================================================

  Widget _buildBottomNavigation() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      backgroundColor: Colors.white,
      indicatorColor: _primaryLight,
      elevation: 0,
      height: 72,
      onDestinationSelected: _navigate,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(
            Icons.home_rounded,
            color: _primary,
          ),
          label: 'Beranda',
        ),
        NavigationDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(
            Icons.groups_rounded,
            color: _primary,
          ),
          label: 'Organisasi',
        ),
        NavigationDestination(
          icon: Icon(Icons.assignment_outlined),
          selectedIcon: Icon(
            Icons.assignment_rounded,
            color: _primary,
          ),
          label: 'Tugas',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(
            Icons.person_rounded,
            color: _primary,
          ),
          label: 'Profil',
        ),
      ],
    );
  }

  // ==================================================
  // DASHBOARD RESPONSIF
  // ==================================================

  Widget _buildPages() {
    return IndexedStack(
      index: _selectedIndex,
      children: [
        _buildHome(),
        _buildWorkspace(),
        _buildTasks(),
        _buildProfile(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: isDesktop
            ? Row(
                children: [
                  _buildSidebar(),
                  Expanded(
                    child: _buildPages(),
                  ),
                ],
              )
            : _buildPages(),
      ),
      bottomNavigationBar: isDesktop ? null : _buildBottomNavigation(),
    );
  }
}
