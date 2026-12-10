import 'dart:async';

import 'package:flutter/material.dart';

import '../../division/data/division_model.dart';
import '../../division/data/division_repository.dart';
import '../../member/data/member_repository.dart';
import '../../member/data/member_role.dart';
import '../../member/data/organization_member.dart';

import '../data/activity_repository.dart';
import '../data/organization_activity.dart';

const _muted = Color(0xFF64748B);
const _border = Color(0xFFE2E8F0);

String _formatDate(DateTime date) {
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

  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '${date.day} ${months[date.month - 1]} '
      '${date.year}, $hour:$minute';
}

class ActivityScreen extends StatefulWidget {
  final String organizationId;
  final String organizationName;

  const ActivityScreen({
    super.key,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _memberRepository = MemberRepository();

  late final Stream<OrganizationMember?> _membership;

  @override
  void initState() {
    super.initState();

    _membership = _memberRepository.watchMyMembership(
      widget.organizationId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationMember?>(
      stream: _membership,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Gagal memeriksa keanggotaan.'),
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

        final member = snapshot.data;

        if (member == null) {
          return const Scaffold(
            body: Center(
              child: Text('Keanggotaan tidak tersedia.'),
            ),
          );
        }

        return _ActivityContent(
          key: ValueKey(
            '${widget.organizationId}-'
            '${member.role.name}-${member.divisionId}',
          ),
          organizationId: widget.organizationId,
          organizationName: widget.organizationName,
          member: member,
        );
      },
    );
  }
}

class _ActivityContent extends StatefulWidget {
  final String organizationId;
  final String organizationName;
  final OrganizationMember member;

  const _ActivityContent({
    super.key,
    required this.organizationId,
    required this.organizationName,
    required this.member,
  });

  @override
  State<_ActivityContent> createState() => _ActivityContentState();
}

class _ActivityContentState extends State<_ActivityContent> {
  final _repository = ActivityRepository();
  final _divisionRepository = DivisionRepository();

  late final Stream<List<OrganizationActivity>> _activities;

  late final Stream<List<DivisionModel>> _divisions;

  Timer? _timer;

  String _search = '';
  String _filter = 'Semua';

  bool get _isAdmin => widget.member.role == MemberRole.admin;

  bool get _canCreate =>
      _isAdmin ||
      (widget.member.role == MemberRole.coordinator &&
          widget.member.divisionId != null &&
          widget.member.divisionId!.isNotEmpty);

  @override
  void initState() {
    super.initState();

    _activities = _repository.watchActivities(
      organizationId: widget.organizationId,
      role: widget.member.role,
      divisionId: widget.member.divisionId,
    );

    _divisions = _divisionRepository.watchDivisions(
      widget.organizationId,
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

  bool _canManage(OrganizationActivity activity) {
    return _isAdmin ||
        (widget.member.role == MemberRole.coordinator &&
            widget.member.divisionId != null &&
            activity.divisionId == widget.member.divisionId);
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
    List<OrganizationActivity> activities,
    List<DivisionModel> divisions, {
    OrganizationActivity? activity,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ActivityForm(
        organizationId: widget.organizationId,
        member: widget.member,
        repository: _repository,
        activities: activities,
        divisions: divisions,
        activity: activity,
      ),
    );

    if (result == true && mounted) {
      _notify('Kegiatan berhasil disimpan.');
    }
  }

  Future<void> _delete(
    OrganizationActivity activity,
  ) async {
    if (!_canManage(activity)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kegiatan?'),
        content: Text(
          'Kegiatan "${activity.name}" akan '
          'dihapus secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _repository.deleteActivity(
        organizationId: widget.organizationId,
        activityId: activity.id,
      );

      _notify('Kegiatan berhasil dihapus.');
    } catch (e) {
      _notify('Gagal menghapus kegiatan: $e');
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Selesai':
        return const Color(0xFF059669);
      case 'Berlangsung':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF2563EB);
    }
  }

  Widget _stat(String label, int count) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 30,
              color: Colors.white,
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
      ),
    );
  }

  Widget _hero(
    List<OrganizationActivity> activities,
  ) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF241044),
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
            Icons.event_note_outlined,
            color: Colors.white,
            size: 42,
          ),
          const SizedBox(height: 18),
          const Text(
            'Agenda Organisasi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.organizationName,
            style: const TextStyle(
              color: Color(0xFFEDE9FE),
            ),
          ),
          const Divider(
            height: 40,
            color: Colors.white24,
          ),
          Row(
            children: [
              _stat('Total', activities.length),
              _stat(
                'Akan Datang',
                activities.where((a) => a.isUpcoming).length,
              ),
              _stat(
                'Selesai',
                activities.where((a) => a.isFinished).length,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _activityCard(
    OrganizationActivity activity,
    List<OrganizationActivity> activities,
    List<DivisionModel> divisions,
  ) {
    final color = _statusColor(activity.status);

    final conflicts = activities
        .where(
          (other) => activity.conflictsWith(other),
        )
        .toList();

    final divisionNames = {
      for (final division in divisions) division.id: division.name,
    };

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: color.withAlpha(24),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    activity.status,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                if (_canManage(activity))
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openForm(
                          activities,
                          divisions,
                          activity: activity,
                        );
                      }

                      if (value == 'delete') {
                        _delete(activity);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Ubah Kegiatan'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus Kegiatan'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              activity.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              activity.description,
              style: const TextStyle(
                color: _muted,
                height: 1.5,
              ),
            ),
            const Divider(height: 30),
            _info(
              Icons.schedule,
              'Mulai: ${_formatDate(activity.startAt)}',
            ),
            const SizedBox(height: 10),
            _info(
              Icons.schedule_outlined,
              'Selesai: ${_formatDate(activity.endAt)}',
            ),
            const SizedBox(height: 10),
            _info(
              Icons.location_on_outlined,
              activity.location.isEmpty
                  ? 'Lokasi belum ditentukan'
                  : activity.location,
            ),
            const SizedBox(height: 10),
            _info(
              Icons.groups_outlined,
              activity.divisionId == null
                  ? 'Seluruh organisasi'
                  : divisionNames[activity.divisionId] ??
                      'Divisi tidak tersedia',
            ),
            if (conflicts.isNotEmpty) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Waktu beririsan dengan: '
                        '${conflicts.map((a) => a.name).join(', ')}',
                        style: const TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, color: _muted, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Kegiatan'),
      ),
      body: StreamBuilder<List<OrganizationActivity>>(
        stream: _activities,
        builder: (context, activitySnapshot) {
          return StreamBuilder<List<DivisionModel>>(
            stream: _divisions,
            builder: (context, divisionSnapshot) {
              if (activitySnapshot.hasError || divisionSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Gagal memuat data: '
                    '${activitySnapshot.error ?? divisionSnapshot.error}',
                  ),
                );
              }

              if (activitySnapshot.connectionState == ConnectionState.waiting ||
                  divisionSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final activities = activitySnapshot.data ?? [];

              final divisions = divisionSnapshot.data ?? [];

              final filtered = activities.where((a) {
                final keyword = _search.toLowerCase();

                return a.name.toLowerCase().contains(keyword) &&
                    (_filter == 'Semua' || a.status == _filter);
              }).toList();

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1100,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      _hero(activities),
                      const SizedBox(height: 24),
                      if (_canCreate)
                        FilledButton.icon(
                          onPressed: () => _openForm(
                            activities,
                            divisions,
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text(
                            'Tambah Kegiatan',
                          ),
                        ),
                      const SizedBox(height: 22),
                      TextField(
                        onChanged: (value) {
                          setState(() => _search = value);
                        },
                        decoration: const InputDecoration(
                          hintText: 'Cari kegiatan...',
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
                          for (final status in [
                            'Semua',
                            'Akan Datang',
                            'Berlangsung',
                            'Selesai',
                          ])
                            ChoiceChip(
                              label: Text(status),
                              selected: _filter == status,
                              onSelected: (_) {
                                setState(
                                  () => _filter = status,
                                );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(
                            child: Text(
                              'Belum ada kegiatan.',
                            ),
                          ),
                        )
                      else
                        for (final activity in filtered)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: 12,
                            ),
                            child: _activityCard(
                              activity,
                              activities,
                              divisions,
                            ),
                          ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ActivityForm extends StatefulWidget {
  final String organizationId;
  final OrganizationMember member;
  final ActivityRepository repository;
  final List<OrganizationActivity> activities;
  final List<DivisionModel> divisions;
  final OrganizationActivity? activity;

  const _ActivityForm({
    required this.organizationId,
    required this.member,
    required this.repository,
    required this.activities,
    required this.divisions,
    this.activity,
  });

  @override
  State<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends State<_ActivityForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _location;

  late DateTime _start;
  late DateTime _end;

  String? _divisionId;
  String? _error;

  bool _saving = false;

  bool get _isAdmin => widget.member.role == MemberRole.admin;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(
      text: widget.activity?.name ?? '',
    );

    _description = TextEditingController(
      text: widget.activity?.description ?? '',
    );

    _location = TextEditingController(
      text: widget.activity?.location ?? '',
    );

    _start = widget.activity?.startAt ??
        DateTime.now().add(const Duration(hours: 1));

    _end = widget.activity?.endAt ?? _start.add(const Duration(hours: 2));

    _divisionId =
        _isAdmin ? widget.activity?.divisionId : widget.member.divisionId;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isStart) async {
    final initial = isStart ? _start : _end;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Pilih waktu',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (time == null || !mounted) return;

    final result = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _start = result;

        if (!_end.isAfter(_start)) {
          _end = _start.add(
            const Duration(hours: 2),
          );
        }
      } else {
        _end = result;
      }
    });
  }

  List<OrganizationActivity> get _conflicts {
    return widget.activities.where((activity) {
      if (activity.id == widget.activity?.id) {
        return false;
      }

      return _start.isBefore(activity.endAt) && _end.isAfter(activity.startAt);
    }).toList();
  }

  Future<void> _save() async {
    if (_saving) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (!_end.isAfter(_start)) {
      setState(() {
        _error = 'Waktu selesai harus setelah waktu mulai.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (widget.activity == null) {
        await widget.repository.createActivity(
          organizationId: widget.organizationId,
          name: _name.text,
          description: _description.text,
          location: _location.text,
          startAt: _start,
          endAt: _end,
          divisionId: _divisionId,
        );
      } else {
        await widget.repository.updateActivity(
          organizationId: widget.organizationId,
          activityId: widget.activity!.id,
          name: _name.text,
          description: _description.text,
          location: _location.text,
          startAt: _start,
          endAt: _end,
          divisionId: _divisionId,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Gagal menyimpan kegiatan: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final conflicts = _conflicts;

    final validDivision = widget.divisions.any(
      (division) => division.id == _divisionId,
    );

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
          widget.activity == null ? 'Tambah Kegiatan' : 'Ubah Kegiatan',
        ),
        content: SizedBox(
          width: 550,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kegiatan',
                    ),
                    validator: (value) {
                      if ((value?.trim().length ?? 0) < 3) {
                        return 'Minimal 3 karakter.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _description,
                    enabled: !_saving,
                    maxLength: 2000,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _location,
                    enabled: !_saving,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi Kegiatan',
                      prefixIcon: Icon(
                        Icons.location_on_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_isAdmin)
                    DropdownButtonFormField<String>(
                      initialValue: validDivision ? _divisionId : '',
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Divisi Penyelenggara',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Seluruh Organisasi'),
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
                                _divisionId = value == null || value.isEmpty
                                    ? null
                                    : value;
                              });
                            },
                    ),
                  const SizedBox(height: 20),
                  const Text('Waktu Mulai'),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => _pickDateTime(true),
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_formatDate(_start)),
                  ),
                  const SizedBox(height: 14),
                  const Text('Waktu Selesai'),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => _pickDateTime(false),
                    icon: const Icon(Icons.schedule),
                    label: Text(_formatDate(_end)),
                  ),
                  if (conflicts.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Peringatan jadwal beririsan:\n'
                        '${conflicts.map((a) => a.name).join('\n')}\n\n'
                        'Periksa apakah kegiatan dapat '
                        'berlangsung secara bersamaan.',
                        style: const TextStyle(
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 14),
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
            icon: const Icon(Icons.check),
            label: Text(
              _saving ? 'Menyimpan...' : 'Simpan',
            ),
          ),
        ],
      ),
    );
  }
}
