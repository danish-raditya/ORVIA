import 'package:flutter/material.dart';

import '../../member/data/member_repository.dart';
import '../../member/data/member_role.dart';
import '../../member/data/organization_member.dart';

import '../data/division_model.dart';
import '../data/division_repository.dart';

class DivisionScreen extends StatefulWidget {
  final String organizationId;
  final String organizationName;

  const DivisionScreen({
    super.key,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  State<DivisionScreen> createState() => _DivisionScreenState();
}

class _DivisionScreenState extends State<DivisionScreen> {
  final _repository = DivisionRepository();
  final _memberRepository = MemberRepository();

  late final Stream<List<DivisionModel>> _divisionStream;
  late final Stream<List<OrganizationMember>> _memberStream;
  late final Stream<OrganizationMember?> _myMemberStream;

  String _search = '';

  static const _primary = Color(0xFF6D28D9);
  static const _background = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);
  static const _muted = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();

    _divisionStream = _repository.watchDivisions(
      widget.organizationId,
    );

    _memberStream = _memberRepository.watchMembers(
      widget.organizationId,
    );

    _myMemberStream = _memberRepository.watchMyMembership(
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

  Future<void> _openForm({
    DivisionModel? division,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DivisionForm(
        organizationId: widget.organizationId,
        repository: _repository,
        division: division,
      ),
    );

    if (result == true && mounted) {
      _notify(
        division == null
            ? 'Divisi berhasil dibuat.'
            : 'Divisi berhasil diperbarui.',
      );
    }
  }

  Future<void> _assignMember(
    DivisionModel division,
    List<OrganizationMember> members,
  ) async {
    final available = members.where((member) {
      return member.role != MemberRole.admin &&
          member.divisionId != division.id;
    }).toList();

    if (available.isEmpty) {
      _notify('Tidak ada anggota yang dapat ditambahkan.');
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AssignMemberDialog(
        organizationId: widget.organizationId,
        division: division,
        members: available,
        repository: _repository,
      ),
    );

    if (result == true && mounted) {
      _notify('Divisi anggota berhasil diperbarui.');
    }
  }

  Widget _hero(int total, int members) {
    return Container(
      padding: const EdgeInsets.all(28),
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
          const Icon(
            Icons.account_tree_outlined,
            color: Colors.white,
            size: 40,
          ),
          const SizedBox(height: 20),
          const Text(
            'Struktur Organisasi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Atur pembagian tim dan tanggung jawab '
            'setiap anggota.',
            style: TextStyle(
              color: Color(0xFFEDE9FE),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.white24),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _heroStat('$total', 'Total Divisi'),
              ),
              Expanded(
                child: _heroStat(
                  '$members',
                  'Anggota dalam Divisi',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFDDD6FE),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _divisionCard(
    DivisionModel division,
    List<OrganizationMember> members,
    bool isAdmin,
  ) {
    final assigned = members
        .where(
          (member) => member.divisionId == division.id,
        )
        .toList();

    final coordinators = assigned
        .where(
          (member) => member.role == MemberRole.coordinator,
        )
        .toList();

    return Container(
      padding: const EdgeInsets.all(22),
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
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  division.initials,
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  division.name,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (isAdmin)
                IconButton(
                  tooltip: 'Ubah Divisi',
                  onPressed: () => _openForm(
                    division: division,
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            division.description.isEmpty
                ? 'Belum ada deskripsi.'
                : division.description,
            style: const TextStyle(
              color: _muted,
              height: 1.5,
            ),
          ),
          const Divider(height: 32),
          Row(
            children: [
              const Icon(
                Icons.groups_outlined,
                size: 19,
                color: _primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${assigned.length} anggota'),
              ),
              Text(
                '${coordinators.length} koordinator',
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (assigned.isEmpty)
            const Text(
              'Belum ada anggota dalam divisi ini.',
              style: TextStyle(color: _muted),
            )
          else
            for (final member in assigned)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFFEDE9FE),
                      child: Text(
                        member.initials,
                        style: const TextStyle(
                          fontSize: 11,
                          color: _primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(member.displayName),
                    ),
                    Text(
                      member.roleLabel,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          if (isAdmin) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _assignMember(
                  division,
                  members,
                ),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Tempatkan Anggota'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationMember?>(
      stream: _myMemberStream,
      builder: (context, mySnapshot) {
        final isAdmin =
            !mySnapshot.hasError && mySnapshot.data?.role == MemberRole.admin;

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            title: const Text('Kelola Divisi'),
          ),
          floatingActionButton: isAdmin
              ? FloatingActionButton.extended(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Divisi'),
                )
              : null,
          body: StreamBuilder<List<DivisionModel>>(
            stream: _divisionStream,
            builder: (context, divisionSnapshot) {
              return StreamBuilder<List<OrganizationMember>>(
                stream: _memberStream,
                builder: (context, memberSnapshot) {
                  if (divisionSnapshot.hasError ||
                      memberSnapshot.hasError ||
                      mySnapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Gagal memuat data organisasi.\n'
                          '${divisionSnapshot.error ?? memberSnapshot.error ?? mySnapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  if (divisionSnapshot.connectionState ==
                          ConnectionState.waiting ||
                      memberSnapshot.connectionState ==
                          ConnectionState.waiting ||
                      mySnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (mySnapshot.data == null) {
                    return const Center(
                      child: Text('Keanggotaan tidak tersedia.'),
                    );
                  }

                  final divisions = divisionSnapshot.data ?? [];

                  final members = memberSnapshot.data ?? [];

                  final divisionIds =
                      divisions.map((division) => division.id).toSet();

                  final assignedCount = members
                      .where(
                        (member) => divisionIds.contains(
                          member.divisionId,
                        ),
                      )
                      .length;

                  final filtered = divisions
                      .where(
                        (division) => division.name.toLowerCase().contains(
                              _search.trim().toLowerCase(),
                            ),
                      )
                      .toList();

                  return SafeArea(
                    child: Center(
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
                            Text(
                              widget.organizationName,
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Kelola struktur dan anggota divisi.',
                              style: TextStyle(color: _muted),
                            ),
                            const SizedBox(height: 24),
                            _hero(
                              divisions.length,
                              assignedCount,
                            ),
                            const SizedBox(height: 26),
                            TextField(
                              onChanged: (value) {
                                setState(() => _search = value);
                              },
                              decoration: const InputDecoration(
                                hintText: 'Cari divisi...',
                                prefixIcon: Icon(Icons.search),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (filtered.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(30),
                                child: Center(
                                  child: Text(
                                    'Belum ada divisi yang ditemukan.',
                                  ),
                                ),
                              )
                            else
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final width = constraints.maxWidth;

                                  return Wrap(
                                    spacing: 16,
                                    runSpacing: 16,
                                    children: [
                                      for (final division in filtered)
                                        SizedBox(
                                          width: width >= 800
                                              ? (width - 16) / 2
                                              : width,
                                          child: _divisionCard(
                                            division,
                                            members,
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
          ),
        );
      },
    );
  }
}

// ====================================================
// FORM TAMBAH DAN UBAH DIVISI
// ====================================================

class _DivisionForm extends StatefulWidget {
  final String organizationId;
  final DivisionRepository repository;
  final DivisionModel? division;

  const _DivisionForm({
    required this.organizationId,
    required this.repository,
    this.division,
  });

  @override
  State<_DivisionForm> createState() => _DivisionFormState();
}

class _DivisionFormState extends State<_DivisionForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(
      text: widget.division?.name ?? '',
    );

    _description = TextEditingController(
      text: widget.division?.description ?? '',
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

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (widget.division == null) {
        await widget.repository.createDivision(
          organizationId: widget.organizationId,
          name: _name.text,
          description: _description.text,
        );
      } else {
        await widget.repository.updateDivision(
          organizationId: widget.organizationId,
          divisionId: widget.division!.id,
          name: _name.text,
          description: _description.text,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal menyimpan divisi: $e');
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
        title: Text(
          widget.division == null ? 'Tambah Divisi' : 'Ubah Divisi',
        ),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nama Divisi',
                      hintText: 'Contoh: Media Kreatif',
                      prefixIcon: Icon(Icons.account_tree),
                    ),
                    validator: (value) {
                      final name = value?.trim() ?? '';

                      if (name.length < 3 || name.length > 100) {
                        return 'Gunakan 3–100 karakter.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _description,
                    enabled: !_saving,
                    maxLength: 500,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Divisi',
                    ),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),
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

// ====================================================
// FORM PENEMPATAN ANGGOTA
// ====================================================

class _AssignMemberDialog extends StatefulWidget {
  final String organizationId;
  final DivisionModel division;
  final List<OrganizationMember> members;
  final DivisionRepository repository;

  const _AssignMemberDialog({
    required this.organizationId,
    required this.division,
    required this.members,
    required this.repository,
  });

  @override
  State<_AssignMemberDialog> createState() => _AssignMemberDialogState();
}

class _AssignMemberDialogState extends State<_AssignMemberDialog> {
  String? _selectedUid;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final uid = _selectedUid;

    if (uid == null || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.repository.assignMember(
        organizationId: widget.organizationId,
        divisionId: widget.division.id,
        memberUid: uid,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal menempatkan anggota: $e');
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
        title: const Text('Tempatkan Anggota'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Divisi: ${widget.division.name}'),
                const SizedBox(height: 20),
                DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedUid,
                  hint: const Text('Pilih anggota'),
                  items: widget.members.map((member) {
                    return DropdownMenuItem<String>(
                      value: member.uid,
                      child: Text(
                        '${member.displayName} (${member.roleLabel})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() => _selectedUid = value);
                        },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Penempatan ini akan mengganti divisi '
                  'anggota sebelumnya jika ada. '
                  'Periksa kembali tugas yang sudah diberikan.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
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
            onPressed: _saving || _selectedUid == null ? null : _save,
            child: Text(
              _saving ? 'Menyimpan...' : 'Tempatkan',
            ),
          ),
        ],
      ),
    );
  }
}
