import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../profile/data/user_model.dart';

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

  static const _primary = Color(0xFF6D28D9);
  static const _background = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textSecondary = Color(0xFF64748B);

  UserModel get user => widget.user;

  String get _firstName {
    final name = user.fullName.trim();

    if (name.isEmpty) return 'User';

    return name.split(RegExp(r'\s+')).first;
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
        title: const Text('Sign out?'),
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
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _signOut();
    }
  }

  Widget _avatar({double radius = 26}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFEDE9FE),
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
        fontSize: 19,
        color: _textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'orvia.',
                style: TextStyle(
                  color: _primary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Welcome back,',
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                ),
              ),
              Text(
                '$_firstName!',
                style: const TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Profil saya',
          onPressed: () {
            setState(() => _selectedIndex = 3);
          },
          icon: _avatar(),
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF281348),
            Color(0xFF6D28D9),
            Color(0xFF8B5CF6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'YOUR PRODUCTIVITY SPACE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Great teams\nstart here.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Organize your work. Connect your team. '
            'Make every moment count.',
            style: TextStyle(
              color: Color(0xFFEDE9FE),
              fontSize: 13,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              setState(() => _selectedIndex = 1);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _primary,
            ),
            icon: const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
            ),
            label: const Text('Explore Workspace'),
          ),
        ],
      ),
    );
  }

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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Color(0xFFEDE9FE),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 36,
              color: _primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildHeader(),
        const SizedBox(height: 24),
        _buildHeroCard(),
        const SizedBox(height: 28),
        _sectionTitle('Quick Actions'),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _quickAction(
                icon: Icons.groups_2_outlined,
                title: 'Workspace',
                subtitle: 'Manage your team',
                color: _primary,
                onTap: () {
                  setState(() => _selectedIndex = 1);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _quickAction(
                icon: Icons.task_alt_rounded,
                title: 'My Tasks',
                subtitle: 'Track your work',
                color: const Color(0xFF2563EB),
                onTap: () {
                  setState(() => _selectedIndex = 2);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _sectionTitle('Your Workspace'),
        const SizedBox(height: 14),
        _emptyCard(
          icon: Icons.apartment_rounded,
          title: 'Your team starts here',
          description: 'Workspace organisasi akan tersedia '
              'pada tahap pengembangan berikutnya.',
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildWorkspace() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _sectionTitle('Workspaces'),
        const SizedBox(height: 8),
        const Text(
          'One place for all your organizations.',
          style: TextStyle(color: _textSecondary),
        ),
        const SizedBox(height: 24),
        _emptyCard(
          icon: Icons.groups_2_rounded,
          title: 'Organization Workspace',
          description: 'Fitur membuat dan bergabung ke organisasi '
              'belum diimplementasikan.',
        ),
      ],
    );
  }

  Widget _buildTasks() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _sectionTitle('My Tasks'),
        const SizedBox(height: 8),
        const Text(
          'Stay focused on what matters.',
          style: TextStyle(color: _textSecondary),
        ),
        const SizedBox(height: 24),
        _emptyCard(
          icon: Icons.assignment_outlined,
          title: 'Task Management',
          description: 'Manajemen tugas akan tersedia setelah '
              'integrasi database organisasi selesai.',
        ),
      ],
    );
  }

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
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _sectionTitle('My Profile'),
        const SizedBox(height: 28),
        Center(child: _avatar(radius: 48)),
        const SizedBox(height: 16),
        Text(
          user.fullName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          user.email,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _textSecondary,
          ),
        ),
        const SizedBox(height: 28),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _border),
          ),
          child: Column(
            children: [
              _profileItem(
                icon: Icons.person_outline,
                label: 'Full Name',
                value: user.fullName,
              ),
              const Divider(height: 1),
              _profileItem(
                icon: Icons.email_outlined,
                label: 'Email Address',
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
                icon: Icons.business_outlined,
                label: 'Institution',
                value: user.institution,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 54,
          child: OutlinedButton.icon(
            onPressed: _isSigningOut ? null : _confirmSignOut,
            icon: const Icon(Icons.logout_rounded),
            label: Text(
              _isSigningOut ? 'Signing out...' : 'Sign Out',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(
                color: Color(0xFFFECACA),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildHome(),
            _buildWorkspace(),
            _buildTasks(),
            _buildProfile(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFEDE9FE),
        elevation: 0,
        height: 72,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(
              Icons.home_rounded,
              color: _primary,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(
              Icons.groups_rounded,
              color: _primary,
            ),
            label: 'Workspace',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(
              Icons.assignment_rounded,
              color: _primary,
            ),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(
              Icons.person_rounded,
              color: _primary,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
