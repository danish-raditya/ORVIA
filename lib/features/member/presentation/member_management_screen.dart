import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/member_repository.dart';
import '../data/member_role.dart';
import '../data/organization_member.dart';

class MemberManagementScreen extends StatefulWidget {
  final String organizationId;
  final String organizationName;

  const MemberManagementScreen({
    super.key,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  State<MemberManagementScreen> createState() => _MemberManagementScreenState();
}

class _MemberManagementScreenState extends State<MemberManagementScreen> {
  final _repository = MemberRepository();

  late final Stream<List<OrganizationMember>> _membersStream;

  late final Stream<OrganizationMember?> _myMembershipStream;

  String _search = '';
  MemberRole? _filter;

  static const _primary = Color(0xFF6D28D9);
  static const _background = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);
  static const _muted = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();

    _membersStream = _repository.watchMembers(
      widget.organizationId,
    );

    _myMembershipStream = _repository.watchMyMembership(
      widget.organizationId,
    );
  }

  String _roleLabel(MemberRole role) {
    switch (role) {
      case MemberRole.admin:
        return 'Admin';
      case MemberRole.coordinator:
        return 'Koordinator';
      case MemberRole.member:
        return 'Anggota';
    }
  }

  Color _roleColor(MemberRole role) {
    switch (role) {
      case MemberRole.admin:
        return const Color(0xFF6D28D9);
      case MemberRole.coordinator:
        return const Color(0xFF2563EB);
      case MemberRole.member:
        return const Color(0xFF059669);
    }
  }

  IconData _roleIcon(MemberRole role) {
    switch (role) {
      case MemberRole.admin:
        return Icons.admin_panel_settings_outlined;
      case MemberRole.coordinator:
        return Icons.groups_2_outlined;
      case MemberRole.member:
        return Icons.person_outline_rounded;
    }
  }

  void _notify(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _addMember() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddMemberDialog(
        repository: _repository,
        organizationId: widget.organizationId,
      ),
    );

    if (result == true && mounted) {
      _notify('Anggota berhasil ditambahkan.');
    }
  }

  Widget _hero(int total) {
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
          const Icon(
            Icons.groups_2_rounded,
            color: Colors.white,
            size: 42,
          ),
          const SizedBox(height: 20),
          const Text(
            'Tim yang hebat,\norganisasi yang kuat.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Kelola anggota dan bagikan '
            'tanggung jawab dengan mudah.',
            style: TextStyle(
              color: Color(0xFFEDE9FE),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          Text(
            total.toString().padLeft(2, '0'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 44,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Text(
            'TOTAL ANGGOTA',
            style: TextStyle(
              color: Color(0xFFDDD6FE),
              letterSpacing: 1.5,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(MemberRole role, int count) {
    final color = _roleColor(role);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_roleIcon(role), color: color),
          const SizedBox(height: 14),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            _roleLabel(role),
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statistics(
    List<OrganizationMember> members,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final role in MemberRole.values)
              SizedBox(
                width: width >= 340 ? (width - 24) / 3 : width,
                child: _statCard(
                  role,
                  members.where((m) => m.role == role).length,
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _showDetails(
    OrganizationMember member,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(member.displayName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Jabatan: ${member.roleLabel}'),
              const SizedBox(height: 12),
              Text('Divisi: ${member.divisionLabel}'),
              const SizedBox(height: 16),
              const Text('ID Pengguna'),
              SelectableText(member.uid),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: member.uid),
              );
              _notify('ID pengguna disalin.');
            },
            icon: const Icon(Icons.copy),
            label: const Text('Salin ID'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _memberCard(OrganizationMember member) {
    final color = _roleColor(member.role);
    final isMe = member.uid == _repository.currentUid;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: color.withAlpha(25),
          child: Text(
            member.initials,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        title: Text(
          isMe ? '${member.displayName} (Saya)' : member.displayName,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(member.divisionLabel),
              const SizedBox(height: 6),
              Text(
                member.roleLabel,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
        ),
        onTap: () => _showDetails(member),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationMember?>(
      stream: _myMembershipStream,
      builder: (context, mySnapshot) {
        final isAdmin =
            !mySnapshot.hasError && mySnapshot.data?.role == MemberRole.admin;

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            title: const Text('Kelola Anggota'),
          ),
          floatingActionButton: isAdmin
              ? FloatingActionButton.extended(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  onPressed: _addMember,
                  icon: const Icon(Icons.person_add),
                  label: const Text('Tambah Anggota'),
                )
              : null,
          body: StreamBuilder<List<OrganizationMember>>(
            stream: _membersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Gagal memuat anggota.\n'
                      '${snapshot.error}',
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

              final members = snapshot.data ?? [];

              final keyword = _search.trim().toLowerCase();

              final filtered = members.where((m) {
                final matchesRole = _filter == null || m.role == _filter;

                final matchesSearch =
                    m.displayName.toLowerCase().contains(keyword) ||
                        m.uid.toLowerCase().contains(keyword) ||
                        m.divisionLabel.toLowerCase().contains(keyword);

                return matchesRole && matchesSearch;
              }).toList();

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1100,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      24,
                      24,
                      24,
                      110,
                    ),
                    children: [
                      const Text(
                        'Tim Organisasi',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.organizationName,
                        style: const TextStyle(
                          color: _muted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _hero(members.length),
                      const SizedBox(height: 18),
                      _statistics(members),
                      const SizedBox(height: 28),
                      const Text(
                        'Daftar Anggota',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        onChanged: (value) {
                          setState(() => _search = value);
                        },
                        decoration: const InputDecoration(
                          hintText: 'Cari nama anggota...',
                          prefixIcon: Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Semua'),
                            selected: _filter == null,
                            onSelected: (_) {
                              setState(() => _filter = null);
                            },
                          ),
                          for (final role in MemberRole.values)
                            ChoiceChip(
                              label: Text(_roleLabel(role)),
                              selected: _filter == role,
                              onSelected: (_) {
                                setState(() => _filter = role);
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: Text(
                              'Tidak ada anggota ditemukan.',
                            ),
                          ),
                        )
                      else
                        for (final member in filtered)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: 10,
                            ),
                            child: _memberCard(member),
                          ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ====================================================
// DIALOG TAMBAH ANGGOTA
// ====================================================

class _AddMemberDialog extends StatefulWidget {
  final MemberRepository repository;
  final String organizationId;

  const _AddMemberDialog({
    required this.repository,
    required this.organizationId,
  });

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final _formKey = GlobalKey<FormState>();

  final _uidController = TextEditingController();
  final _nameController = TextEditingController();
  final _divisionController = TextEditingController();

  MemberRole _role = MemberRole.member;

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _uidController.dispose();
    _nameController.dispose();
    _divisionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.repository.addMember(
        organizationId: widget.organizationId,
        uid: _uidController.text,
        fullName: _nameController.text,
        role: _role,
        divisionId: _divisionController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.code == 'permission-denied'
            ? 'Akses ditolak. Pastikan pengguna sudah '
                'melengkapi profil dan aturan database '
                'telah diperbarui.'
            : 'Gagal menambah anggota: ${e.code}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.person_add_alt_1_rounded,
              color: Color(0xFF6D28D9),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text('Tambah Anggota'),
            ),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tambahkan pengguna ORVIA '
                    'ke organisasi ini.',
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _uidController,
                    enabled: !_saving,
                    decoration: const InputDecoration(
                      labelText: 'ID Pengguna (UID)',
                      prefixIcon: Icon(Icons.badge_outlined),
                      hintText: 'Masukkan UID akun',
                    ),
                    validator: (value) {
                      final uid = value?.trim() ?? '';

                      if (uid.isEmpty ||
                          uid.length > 128 ||
                          uid.contains('/')) {
                        return 'ID pengguna tidak valid.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    enabled: !_saving,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      if ((value?.trim().length ?? 0) < 3) {
                        return 'Nama minimal 3 karakter.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Jabatan',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<MemberRole>(
                    isExpanded: true,
                    value: _role,
                    items: const [
                      DropdownMenuItem(
                        value: MemberRole.member,
                        child: Text('Anggota'),
                      ),
                      DropdownMenuItem(
                        value: MemberRole.coordinator,
                        child: Text('Koordinator'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (role) {
                            if (role != null) {
                              setState(() => _role = role);
                            }
                          },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _divisionController,
                    enabled: !_saving,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Divisi (opsional)',
                      hintText: 'media-kreatif',
                      prefixIcon: Icon(Icons.account_tree),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pengguna harus sudah terdaftar '
                    'dan melengkapi profil ORVIA.',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.check),
            label: Text(
              _saving ? 'Menyimpan...' : 'Tambah Anggota',
            ),
          ),
        ],
      ),
    );
  }
}
