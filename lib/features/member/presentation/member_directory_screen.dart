import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../division/data/division_model.dart';
import '../../division/data/division_repository.dart';
import '../../member/data/member_role.dart';

import '../data/member_record.dart';
import '../data/member_record_repository.dart';
import '../data/member_repository.dart';
import '../data/organization_member.dart';

import 'member_management_screen.dart';
import '../data/account_link_repository.dart';

const _primary = Color(0xFF6D28D9);
const _background = Color(0xFFF8FAFC);
const _border = Color(0xFFE2E8F0);
const _muted = Color(0xFF64748B);
const _dark = Color(0xFF0F172A);

class MemberDirectoryScreen extends StatefulWidget {
  final String organizationId;
  final String organizationName;

  const MemberDirectoryScreen({
    super.key,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  State<MemberDirectoryScreen> createState() => _MemberDirectoryScreenState();
}

class _MemberDirectoryScreenState extends State<MemberDirectoryScreen> {
  final _repository = MemberRecordRepository();
  final _accountLinkRepository = AccountLinkRepository();
  final _divisionRepository = DivisionRepository();
  final _memberRepository = MemberRepository();

  late final Stream<List<MemberRecord>> _records;
  late final Stream<List<DivisionModel>> _divisions;
  late final Stream<OrganizationMember?> _membership;

  String _search = '';
  String _filter = 'all';

  @override
  void initState() {
    super.initState();

    _records = _repository.watchRecords(
      widget.organizationId,
    );

    _divisions = _divisionRepository.watchDivisions(
      widget.organizationId,
    );

    _membership = _memberRepository.watchMyMembership(
      widget.organizationId,
    );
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

  Future<void> _openForm(
    List<DivisionModel> divisions, {
    MemberRecord? member,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MemberForm(
        organizationId: widget.organizationId,
        repository: _repository,
        divisions: divisions,
        member: member,
      ),
    );

    if (result == true && mounted) {
      _notify(
        member == null
            ? 'Anggota berhasil ditambahkan.'
            : 'Data anggota berhasil diperbarui.',
      );
    }
  }

  Future<void> _linkMemberAccount(
    MemberRecord member,
  ) async {
    final controller = TextEditingController();

    String? errorMessage;
    bool saving = false;
    bool verified = false;

    try {
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return PopScope(
                canPop: !saving,
                child: AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  title: const Row(
                    children: [
                      Icon(
                        Icons.link_rounded,
                        color: Color(0xFF6D28D9),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Hubungkan Akun',
                        ),
                      ),
                    ],
                  ),
                  content: SizedBox(
                    width: 460,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor: const Color(
                                    0xFF6D28D9,
                                  ),
                                  child: Text(
                                    member.initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  member.fullName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF281348),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'NIM: ${member.nim}',
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  member.roleLabel,
                                  style: const TextStyle(
                                    color: Color(0xFF6D28D9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'ID Akun Anggota',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: controller,
                            enabled: !saving,
                            decoration: const InputDecoration(
                              hintText: 'Tempel ID akun',
                              prefixIcon: Icon(Icons.fingerprint),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'ID akun dapat disalin oleh '
                            'anggota melalui menu Profil '
                            '→ Identitas Saya. Pastikan NIM '
                            'pada profil akun sama dengan '
                            'NIM anggota.',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: verified,
                            title: const Text(
                              'Saya telah memverifikasi '
                              'pemilik akun ini.',
                              style: TextStyle(fontSize: 13),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: saving
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      verified = value ?? false;
                                    });
                                  },
                          ),
                          if (errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              errorMessage!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: saving
                          ? null
                          : () {
                              Navigator.pop(
                                dialogContext,
                                false,
                              );
                            },
                      child: const Text('Batal'),
                    ),
                    FilledButton.icon(
                      onPressed: saving || !verified
                          ? null
                          : () async {
                              if (controller.text.trim().isEmpty) {
                                setDialogState(() {
                                  errorMessage = 'Masukkan ID akun.';
                                });
                                return;
                              }

                              setDialogState(() {
                                saving = true;
                                errorMessage = null;
                              });

                              try {
                                await _accountLinkRepository.linkAccount(
                                  organizationId: widget.organizationId,
                                  recordId: member.id,
                                  accountUid: controller.text,
                                );

                                if (!dialogContext.mounted) {
                                  return;
                                }

                                Navigator.pop(
                                  dialogContext,
                                  true,
                                );
                              } catch (error) {
                                if (!dialogContext.mounted) {
                                  return;
                                }

                                setDialogState(() {
                                  saving = false;

                                  errorMessage = error is FirebaseException &&
                                          error.code == 'permission-denied'
                                      ? 'Akses ditolak. Periksa '
                                          'ID akun, NIM profil, '
                                          'dan Security Rules.'
                                      : 'Gagal menghubungkan: '
                                          '$error';
                                });
                              }
                            },
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.link),
                      label: Text(
                        saving ? 'Menghubungkan...' : 'Hubungkan Akun',
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );

      if (result == true && mounted) {
        _notify('Akun anggota berhasil dihubungkan.');
      }
    } finally {
      controller.dispose();
    }
  }

  void _openAccounts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MemberManagementScreen(
          organizationId: widget.organizationId,
          organizationName: widget.organizationName,
        ),
      ),
    );
  }

  Color _roleColor(String role) {
    return role == 'coordinator'
        ? const Color(0xFF2563EB)
        : const Color(0xFF059669);
  }

  Widget _hero(List<MemberRecord> members) {
    final coordinators = members
        .where(
          (member) => member.role == 'coordinator',
        )
        .length;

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
            Icons.groups_rounded,
            color: Colors.white,
            size: 40,
          ),
          const SizedBox(height: 18),
          const Text(
            'Tim Organisasi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.organizationName,
            style: const TextStyle(
              color: Color(0xFFEDE9FE),
              fontSize: 14,
            ),
          ),
          const Divider(
            height: 40,
            color: Colors.white24,
          ),
          Row(
            children: [
              _heroStat(
                '${members.length}',
                'Total Terdata',
              ),
              _heroStat(
                '$coordinators',
                'Koordinator',
              ),
              _heroStat(
                '${members.length - coordinators}',
                'Anggota',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String count, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFDDD6FE),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _memberCard(
    MemberRecord member,
    List<DivisionModel> divisions,
    bool isAdmin,
  ) {
    final color = _roleColor(member.role);

    final divisionNames = {
      for (final division in divisions) division.id: division.name,
    };

    final divisionName = member.divisionId == null
        ? 'Belum memiliki divisi'
        : divisionNames[member.divisionId] ?? 'Divisi tidak ditemukan';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withAlpha(25),
                child: Text(
                  member.initials,
                  style: TextStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.fullName,
                      style: const TextStyle(
                        fontSize: 17,
                        color: _dark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'NIM: ${member.nim}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAdmin && !member.hasAccount)
                IconButton(
                  tooltip: 'Hubungkan Akun',
                  onPressed: () => _linkMemberAccount(member),
                  icon: const Icon(
                    Icons.link_rounded,
                    color: Color(0xFF6D28D9),
                  ),
                ),
              if (isAdmin && !member.hasAccount)
                IconButton(
                  tooltip: 'Ubah Anggota',
                  onPressed: () => _openForm(
                    divisions,
                    member: member,
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
              if (member.hasAccount)
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF059669),
                ),
            ],
          ),
          const Divider(height: 32),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: color.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  member.roleLabel,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  member.hasAccount ? 'Akun terhubung' : 'Tanpa akun',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.account_tree_outlined,
                size: 18,
                color: _muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  divisionName,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState(
    bool isAdmin,
    List<DivisionModel> divisions,
  ) {
    return Container(
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.groups_outlined,
            size: 60,
            color: _primary,
          ),
          const SizedBox(height: 20),
          const Text(
            'Belum ada anggota terdata',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tambahkan anggota untuk mulai '
            'mengelola tim organisasi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _openForm(divisions),
              icon: const Icon(Icons.person_add),
              label: const Text('Tambah Anggota'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _error(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: _muted,
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text('Gagal memuat data anggota.'),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationMember?>(
      stream: _membership,
      builder: (context, membershipSnapshot) {
        if (membershipSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Kelola Anggota'),
            ),
            body: _error(membershipSnapshot.error),
          );
        }

        if (membershipSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final membership = membershipSnapshot.data;

        if (membership == null || membership.role != MemberRole.admin) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Kelola Anggota'),
            ),
            body: const Center(
              child: Text(
                'Halaman ini khusus admin organisasi.',
              ),
            ),
          );
        }

        const isAdmin = true;

        return StreamBuilder<List<DivisionModel>>(
          stream: _divisions,
          builder: (context, divisionSnapshot) {
            return StreamBuilder<List<MemberRecord>>(
              stream: _records,
              builder: (context, memberSnapshot) {
                final divisions = divisionSnapshot.data ?? [];

                final loading = divisionSnapshot.connectionState ==
                        ConnectionState.waiting ||
                    memberSnapshot.connectionState == ConnectionState.waiting;

                final hasError =
                    divisionSnapshot.hasError || memberSnapshot.hasError;

                final members = memberSnapshot.data ?? [];

                final filtered = members.where((member) {
                  final keyword = _search.trim().toLowerCase();

                  final matchesSearch =
                      member.fullName.toLowerCase().contains(keyword) ||
                          member.nim.contains(keyword);

                  final matchesRole =
                      _filter == 'all' || member.role == _filter;

                  return matchesSearch && matchesRole;
                }).toList();

                return Scaffold(
                  backgroundColor: _background,
                  appBar: AppBar(
                    title: const Text('Kelola Anggota'),
                    actions: [
                      TextButton.icon(
                        onPressed: _openAccounts,
                        icon: const Icon(
                          Icons.manage_accounts_outlined,
                        ),
                        label: const Text('Akun Login'),
                      ),
                      const SizedBox(width: 10),
                    ],
                  ),
                  floatingActionButton: !loading && !hasError
                      ? FloatingActionButton.extended(
                          backgroundColor: _primary,
                          foregroundColor: Colors.white,
                          onPressed: () => _openForm(divisions),
                          icon: const Icon(
                            Icons.person_add_alt_1,
                          ),
                          label: const Text(
                            'Tambah Anggota',
                          ),
                        )
                      : null,
                  body: hasError
                      ? _error(
                          divisionSnapshot.error ?? memberSnapshot.error,
                        )
                      : loading
                          ? const Center(
                              child: CircularProgressIndicator(),
                            )
                          : Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1200,
                                ),
                                child: ListView(
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    24,
                                    24,
                                    110,
                                  ),
                                  children: [
                                    _hero(members),
                                    const SizedBox(
                                      height: 28,
                                    ),
                                    const Text(
                                      'Daftar Anggota',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 8,
                                    ),
                                    const Text(
                                      'Kelola anggota tanpa '
                                      'harus membuat akun.',
                                      style: TextStyle(
                                        color: _muted,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 20,
                                    ),
                                    TextField(
                                      onChanged: (value) {
                                        setState(
                                          () => _search = value,
                                        );
                                      },
                                      decoration: const InputDecoration(
                                        hintText: 'Cari nama atau NIM...',
                                        prefixIcon: Icon(
                                          Icons.search,
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 16,
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final item in {
                                          'all': 'Semua',
                                          'coordinator': 'Koordinator',
                                          'member': 'Anggota',
                                        }.entries)
                                          ChoiceChip(
                                            label: Text(
                                              item.value,
                                            ),
                                            selected: _filter == item.key,
                                            onSelected: (_) {
                                              setState(
                                                () => _filter = item.key,
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                    const SizedBox(
                                      height: 22,
                                    ),
                                    if (members.isEmpty)
                                      _emptyState(
                                        isAdmin,
                                        divisions,
                                      )
                                    else if (filtered.isEmpty)
                                      const Padding(
                                        padding: EdgeInsets.all(30),
                                        child: Center(
                                          child: Text(
                                            'Anggota tidak ditemukan.',
                                          ),
                                        ),
                                      )
                                    else
                                      LayoutBuilder(
                                        builder: (
                                          context,
                                          constraints,
                                        ) {
                                          final width = constraints.maxWidth;

                                          return Wrap(
                                            spacing: 16,
                                            runSpacing: 16,
                                            children: [
                                              for (final member in filtered)
                                                SizedBox(
                                                  width: width >= 800
                                                      ? (width - 16) / 2
                                                      : width,
                                                  child: _memberCard(
                                                    member,
                                                    divisions,
                                                    isAdmin,
                                                  ),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                );
              },
            );
          },
        );
      },
    );
  }
}

// ==================================================
// FORM TAMBAH DAN UBAH ANGGOTA
// ==================================================

class _MemberForm extends StatefulWidget {
  final String organizationId;
  final MemberRecordRepository repository;
  final List<DivisionModel> divisions;
  final MemberRecord? member;

  const _MemberForm({
    required this.organizationId,
    required this.repository,
    required this.divisions,
    this.member,
  });

  @override
  State<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<_MemberForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _nim;

  String _role = 'member';
  String? _divisionId;

  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.member != null;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(
      text: widget.member?.fullName ?? '',
    );

    _nim = TextEditingController(
      text: widget.member?.nim ?? '',
    );

    _role = widget.member?.role ?? 'member';
    _divisionId = widget.member?.divisionId;

    if (!widget.divisions.any(
      (division) => division.id == _divisionId,
    )) {
      _divisionId = null;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _nim.dispose();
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
      if (_isEditing) {
        await widget.repository.updateMember(
          organizationId: widget.organizationId,
          memberId: widget.member!.id,
          fullName: _name.text,
          nim: _nim.text,
          role: _role,
          divisionId: _divisionId,
        );
      } else {
        await widget.repository.createMember(
          organizationId: widget.organizationId,
          fullName: _name.text,
          nim: _nim.text,
          role: _role,
          divisionId: _divisionId,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.code == 'permission-denied'
            ? 'Akses database ditolak. Pastikan '
                'aturan Firestore terbaru sudah dipublikasikan.'
            : 'Gagal menyimpan: ${error.code}';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
      });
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.person_add_alt_1_rounded,
              color: _primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _isEditing ? 'Ubah Anggota' : 'Tambah Anggota',
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Lengkapi informasi anggota organisasi.',
                    style: TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                      hintText: 'Contoh: Naqib',
                    ),
                    validator: (value) {
                      if ((value?.trim().length ?? 0) < 3) {
                        return 'Nama minimal 3 karakter.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nim,
                    enabled: !_saving && !_isEditing,
                    maxLength: 30,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'NIM',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      if (!RegExp(r'^[0-9]{3,30}$')
                          .hasMatch(value?.trim() ?? '')) {
                        return 'Masukkan NIM yang valid.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jabatan',
                      prefixIcon: Icon(
                        Icons.admin_panel_settings_outlined,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'member',
                        child: Text('Anggota'),
                      ),
                      DropdownMenuItem(
                        value: 'coordinator',
                        child: Text('Koordinator'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _role = value);
                            }
                          },
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    initialValue: _divisionId ?? '',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Divisi',
                      prefixIcon: Icon(
                        Icons.account_tree_outlined,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Belum ada divisi'),
                      ),
                      for (final division in widget.divisions)
                        DropdownMenuItem(
                          value: division.id,
                          child: Text(
                            division.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) {
                            setState(() {
                              _divisionId =
                                  value == null || value.isEmpty ? null : value;
                            });
                          },
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: _primary,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Anggota dapat dicatat tanpa '
                            'akun login. Data tersimpan '
                            'langsung ke database organisasi.',
                            style: TextStyle(
                              color: Color(0xFF4C1D95),
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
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
              _saving ? 'Menyimpan...' : 'Simpan Anggota',
            ),
          ),
        ],
      ),
    );
  }
}
