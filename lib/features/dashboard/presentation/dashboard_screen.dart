import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../organization/presentation/workspace_screen.dart';
import '../../profile/data/user_model.dart';
import '../../profile/presentation/user_identity_screen.dart';
import '../../profile/presentation/edit_profile_screen.dart';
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
  static const _primary = Color(0xFF6D28D9);
  static const _primaryDark = Color(0xFF281348);
  static const _primaryLight = Color(0xFFEDE9FE);
  static const _background = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textSecondary = Color(0xFF64748B);
  static const _green = Color(0xFF059669);
  static const _blue = Color(0xFF2563EB);

  int _selectedIndex = 0;

  bool _isSigningOut = false;

  late Stream<QuerySnapshot<Map<String, dynamic>>> _organizationStream;

  UserModel get user => widget.user;

  static const _navigationLabels = [
    'Beranda',
    'Organisasi',
    'Tugas',
    'Profil',
  ];

  static const _navigationIcons = [
    Icons.dashboard_outlined,
    Icons.apartment_outlined,
    Icons.assignment_outlined,
    Icons.person_outline_rounded,
  ];

  static const _navigationSelectedIcons = [
    Icons.dashboard_rounded,
    Icons.apartment_rounded,
    Icons.assignment_rounded,
    Icons.person_rounded,
  ];

  @override
  void initState() {
    super.initState();

    _initializeStreams();
  }

  @override
  void didUpdateWidget(
    covariant DashboardScreen oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.user.uid != widget.user.uid) {
      _selectedIndex = 0;
      _initializeStreams();
    }
  }

  void _initializeStreams() {
    _organizationStream = FirebaseFirestore.instance
        .collection('memberships')
        .doc(user.uid)
        .collection('organizations')
        .snapshots();
  }

  String get _firstName {
    final name = user.fullName.trim();

    if (name.isEmpty) {
      return 'Pengguna';
    }

    return name.split(RegExp(r'\s+')).first;
  }

  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour >= 4 && hour < 11) {
      return 'Selamat pagi';
    }

    if (hour >= 11 && hour < 15) {
      return 'Selamat siang';
    }

    if (hour >= 15 && hour < 18) {
      return 'Selamat sore';
    }

    return 'Selamat malam';
  }

  String get _formattedDate {
    final now = DateTime.now();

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

    return '${days[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]} '
        '${now.year}';
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? const Color(0xFFDC2626) : _green,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  void _selectPage(int index) {
    if (index == _selectedIndex) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  // =============================================
  // LOGOUT
  // =============================================

  Future<void> _signOut() async {
    if (_isSigningOut) return;

    setState(() {
      _isSigningOut = true;
    });

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      _showMessage(
        'Gagal keluar dari akun.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSigningOut = false;
        });
      }
    }
  }

  Future<void> _confirmSignOut() async {
    if (_isSigningOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.logout_rounded,
                color: Color(0xFFDC2626),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text('Keluar dari akun?'),
              ),
            ],
          ),
          content: const Text(
            'Kamu dapat masuk kembali kapan saja '
            'menggunakan akun ORVIA yang sama.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await _signOut();
    }
  }

  // =============================================
  // IDENTITAS PENGGUNA
  // =============================================

  void _openIdentity() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const UserIdentityScreen(),
      ),
    );
  }

  // =============================================
  // EDIT PROFIL
  // =============================================

  Future<void> _openEditProfile() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EditProfileScreen(
          fullName: user.fullName,
          nim: user.nim,
          institution: user.institution,
        ),
      ),
    );

    if (result == true && mounted) {
      _showMessage(
        'Profil berhasil diperbarui.',
      );
    }
  }

  // =============================================
  // KOMPONEN UMUM
  // =============================================

  Widget _avatar({
    double radius = 26,
  }) {
    final initials = user.initials.trim();

    return CircleAvatar(
      radius: radius,
      backgroundColor: _primaryLight,
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(
          color: _primary,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _sectionTitle(
    String title, {
    String? subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            color: _textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: _textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }

  Widget _surface({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(24),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _pageContainer({
    required List<Widget> children,
    double maxWidth = 1200,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth >= 800 ? 32.0 : 20.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            padding,
            padding,
            padding,
            40,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }

  // =============================================
  // BERANDA - HEADER
  // =============================================

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formattedDate,
                style: const TextStyle(
                  fontSize: 13,
                  color: _textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                '$_greeting, $_firstName!',
                style: const TextStyle(
                  fontSize: 28,
                  color: _textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Kelola organisasi dan pekerjaanmu '
                'dalam satu workspace.',
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        InkWell(
          borderRadius: BorderRadius.circular(50),
          onTap: () => _selectPage(3),
          child: _avatar(radius: 30),
        ),
      ],
    );
  }

  // =============================================
  // BERANDA - HERO CARD
  // =============================================

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF241044),
            Color(0xFF4C1D95),
            Color(0xFF6D28D9),
            Color(0xFF8B5CF6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: -50,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withAlpha(24),
                  width: 30,
                ),
              ),
            ),
          ),
          Positioned(
            right: 65,
            bottom: -95,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'WORKSPACE ORVIA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Satu Tim.\nSatu Tujuan.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    height: 1.12,
                    letterSpacing: -1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Bangun kolaborasi yang lebih baik, '
                  'kelola pekerjaan, dan capai tujuan '
                  'organisasi bersama.',
                  style: TextStyle(
                    color: Color(0xFFEDE9FE),
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _primaryDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 17,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _selectPage(1),
                  icon: const Icon(
                    Icons.apartment_outlined,
                    size: 20,
                  ),
                  label: const Text(
                    'Buka Organisasi',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================
  // BERANDA - JUMLAH ORGANISASI
  // =============================================

  Widget _buildOrganizationOverview() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _organizationStream,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;

        final count = snapshot.data?.docs.length;

        return _surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: _primaryLight,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: _primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 15),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Organisasi Saya',
                          style: TextStyle(
                            fontSize: 17,
                            color: _textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Workspace yang kamu ikuti',
                          style: TextStyle(
                            fontSize: 12,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (loading)
                    const SizedBox(
                      width: 23,
                      height: 23,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _primary,
                      ),
                    )
                  else
                    Text(
                      snapshot.hasError || count == null ? '—' : '$count',
                      style: const TextStyle(
                        fontSize: 34,
                        color: _primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(color: _border),
              const SizedBox(height: 12),
              if (snapshot.hasError) ...[
                const Text(
                  'Data organisasi belum dapat dimuat.',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(
                      _initializeStreams,
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ] else if (count == 0)
                const Text(
                  'Kamu belum tergabung dalam organisasi. '
                  'Buat workspace baru untuk memulai.',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                    height: 1.6,
                  ),
                )
              else if (loading)
                const Text(
                  'Sedang memuat organisasi...',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                  ),
                )
              else
                const Text(
                  'Kelola anggota, divisi, kegiatan, '
                  'dan pekerjaan melalui workspace kamu.',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () => _selectPage(1),
                icon: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                ),
                label: const Text(
                  'Lihat Organisasi',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // =============================================
  // BERANDA - QUICK ACTION
  // =============================================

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
        borderRadius: BorderRadius.circular(22),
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
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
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
                  const Spacer(),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    color: _textSecondary,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 19),
              Text(
                title,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      _quickAction(
        icon: Icons.groups_2_outlined,
        title: 'Organisasi',
        subtitle: 'Kelola tim dan workspace.',
        color: _primary,
        onTap: () => _selectPage(1),
      ),
      _quickAction(
        icon: Icons.assignment_outlined,
        title: 'Tugas Saya',
        subtitle: 'Pantau pekerjaan dan progres.',
        color: _blue,
        onTap: () => _selectPage(2),
      ),
      _quickAction(
        icon: Icons.badge_outlined,
        title: 'Identitas Saya',
        subtitle: 'Lihat dan salin ID pengguna.',
        color: const Color(0xFFD97706),
        onTap: _openIdentity,
      ),
      _quickAction(
        icon: Icons.manage_accounts_outlined,
        title: 'Edit Profil',
        subtitle: 'Perbarui informasi pribadi.',
        color: _green,
        onTap: _openEditProfile,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 340
                ? 2
                : 1;

        const spacing = 14.0;

        final itemWidth =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final action in actions)
              SizedBox(
                width: itemWidth,
                child: action,
              ),
          ],
        );
      },
    );
  }

  // =============================================
  // BERANDA - HALAMAN UTAMA
  // =============================================

  Widget _buildHome() {
    return _pageContainer(
      children: [
        _buildHeader(),
        const SizedBox(height: 26),
        _buildHeroCard(),
        const SizedBox(height: 30),
        _sectionTitle(
          'Ringkasan Workspace',
          subtitle: 'Organisasi yang terhubung dengan akunmu.',
        ),
        const SizedBox(height: 16),
        _buildOrganizationOverview(),
        const SizedBox(height: 30),
        _sectionTitle(
          'Akses Cepat',
          subtitle: 'Akses fitur utama dengan mudah.',
        ),
        const SizedBox(height: 16),
        _buildQuickActions(),
        const SizedBox(height: 30),
        _surface(
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.cloud_done_outlined,
                color: _green,
                size: 28,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Terhubung dengan Firebase',
                      style: TextStyle(
                        fontSize: 15,
                        color: _textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Perubahan data organisasi dan tugas '
                      'disinkronkan melalui Firebase saat '
                      'koneksi tersedia.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =============================================
  // HALAMAN ORGANISASI DAN TUGAS
  // =============================================

  Widget _buildWorkspace() {
    return const WorkspaceScreen();
  }

  Widget _buildTasks() {
    return const TaskWorkspaceScreen();
  }

  // =============================================
  // PROFIL - KARTU IDENTITAS
  // =============================================

  Widget _buildProfileHeader() {
    return _surface(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          _avatar(radius: 50),
          const SizedBox(height: 20),
          Text(
            user.fullName.trim().isEmpty ? 'Pengguna ORVIA' : user.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 25,
              color: _textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: _primaryLight,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'Pengguna ORVIA',
              style: TextStyle(
                color: _primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 26),

          // TOMBOL EDIT PROFIL BARU

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openEditProfile,
              icon: const Icon(
                Icons.edit_outlined,
                size: 20,
              ),
              label: const Text(
                'Edit Profil',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                minimumSize: const Size.fromHeight(52),
                side: const BorderSide(
                  color: _primary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================
  // PROFIL - INFORMASI PRIBADI
  // =============================================

  Widget _profileItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 18,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: _primary,
            size: 25,
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value.trim().isEmpty ? 'Belum diisi' : value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: _textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInformation() {
    return _surface(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _profileItem(
            icon: Icons.person_outline_rounded,
            label: 'Nama Lengkap',
            value: user.fullName,
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          _profileItem(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: user.email,
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          _profileItem(
            icon: Icons.badge_outlined,
            label: 'NIM',
            value: user.nim,
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          _profileItem(
            icon: Icons.school_outlined,
            label: 'Institusi',
            value: user.institution,
          ),
        ],
      ),
    );
  }

  // =============================================
  // PROFIL - PENGATURAN AKUN
  // =============================================

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    Color color = _primary,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 8,
      ),
      leading: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(
          icon,
          color: color,
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color == const Color(0xFFDC2626) ? color : _textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: _textSecondary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: _textSecondary,
      ),
      onTap: onTap,
    );
  }

  Widget _buildAccountSettings() {
    return _surface(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _settingsTile(
            icon: Icons.manage_accounts_outlined,
            title: 'Edit Informasi Pribadi',
            subtitle: 'Ubah nama, NIM, dan institusi.',
            onTap: _openEditProfile,
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          _settingsTile(
            icon: Icons.badge_outlined,
            title: 'Identitas Saya',
            subtitle: 'Lihat dan salin ID akun ORVIA.',
            onTap: _openIdentity,
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          _settingsTile(
            icon: Icons.verified_user_outlined,
            title: 'Keamanan Akun',
            subtitle: 'Autentikasi menggunakan Firebase.',
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (dialogContext) {
                  return AlertDialog(
                    title: const Text(
                      'Keamanan Akun',
                    ),
                    content: const Text(
                      'Akun ORVIA menggunakan '
                      'Firebase Authentication. '
                      'Jangan membagikan password '
                      'kepada siapa pun.\n\n'
                      'Hak akses organisasi ditentukan '
                      'oleh keanggotaan dan jabatan '
                      'di setiap organisasi.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(
                            dialogContext,
                          );
                        },
                        child: const Text('Tutup'),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          _settingsTile(
            icon: Icons.logout_rounded,
            title: _isSigningOut ? 'Sedang keluar...' : 'Keluar dari Akun',
            subtitle: 'Akhiri sesi login perangkat ini.',
            color: const Color(0xFFDC2626),
            onTap: _isSigningOut ? null : _confirmSignOut,
          ),
        ],
      ),
    );
  }

  // =============================================
  // PROFIL - HALAMAN UTAMA
  // =============================================

  Widget _buildProfile() {
    return _pageContainer(
      maxWidth: 650,
      children: [
        _sectionTitle(
          'Profil Saya',
          subtitle: 'Informasi dan identitas akun ORVIA.',
        ),
        const SizedBox(height: 26),
        _buildProfileHeader(),
        const SizedBox(height: 30),
        _sectionTitle('Informasi Pribadi'),
        const SizedBox(height: 15),
        _buildPersonalInformation(),
        const SizedBox(height: 30),
        _sectionTitle('Identitas dan Akun'),
        const SizedBox(height: 15),
        _buildAccountSettings(),
        const SizedBox(height: 35),
        const Center(
          child: Text(
            'ORVIA • Manajemen Organisasi',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 7),
        const Center(
          child: Text(
            'Satu Tim. Satu Tujuan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  // =============================================
  // DESKTOP - NAVIGATION ITEM
  // =============================================

  Widget _sidebarItem(int index) {
    final selected = _selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(
        bottom: 8,
      ),
      child: Material(
        color: selected ? _primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => _selectPage(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 18,
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? _navigationSelectedIcons[index]
                      : _navigationIcons[index],
                  color: selected ? _primary : _textSecondary,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _navigationLabels[index],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? _primary : _textSecondary,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: _primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =============================================
  // DESKTOP - SIDEBAR
  // =============================================

  Widget _buildSidebar() {
    return Container(
      width: 250,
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
              padding: const EdgeInsets.fromLTRB(
                20,
                30,
                20,
                20,
              ),
              children: [
                const Text(
                  'orvia.',
                  style: TextStyle(
                    color: _primary,
                    fontSize: 39,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2.7,
                  ),
                ),
                const SizedBox(height: 5),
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
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 15),
                for (int i = 0; i < _navigationLabels.length; i++)
                  _sidebarItem(i),
                const SizedBox(height: 12),
                const Divider(color: _border),
                const SizedBox(height: 12),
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

                // AKSES EDIT PROFIL DARI SIDEBAR

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.edit_outlined,
                    color: _textSecondary,
                  ),
                  title: const Text(
                    'Edit Profil',
                    style: TextStyle(fontSize: 13),
                  ),
                  onTap: _openEditProfile,
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            color: _border,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(50),
                  onTap: () => _selectPage(3),
                  child: _avatar(radius: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _selectPage(3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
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
                ),
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: _isSigningOut ? null : _confirmSignOut,
                  icon: _isSigningOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.logout_outlined,
                          color: _textSecondary,
                          size: 21,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================
  // MOBILE - BOTTOM NAVIGATION
  // =============================================

  Widget _buildBottomNavigation() {
    return NavigationBar(
      backgroundColor: Colors.white,
      indicatorColor: _primaryLight,
      selectedIndex: _selectedIndex,
      onDestinationSelected: _selectPage,
      destinations: [
        for (int i = 0; i < _navigationLabels.length; i++)
          NavigationDestination(
            icon: Icon(
              _navigationIcons[i],
              color: _textSecondary,
            ),
            selectedIcon: Icon(
              _navigationSelectedIcons[i],
              color: _primary,
            ),
            label: _navigationLabels[i],
          ),
      ],
    );
  }

  // =============================================
  // BUILD RESPONSIVE DASHBOARD
  // =============================================

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1000;

    final pages = [
      _buildHome(),
      _buildWorkspace(),
      _buildTasks(),
      _buildProfile(),
    ];

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: desktop
            ? Row(
                children: [
                  _buildSidebar(),
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: pages,
                    ),
                  ),
                ],
              )
            : IndexedStack(
                index: _selectedIndex,
                children: pages,
              ),
      ),
      bottomNavigationBar: desktop ? null : _buildBottomNavigation(),
    );
  }
}
