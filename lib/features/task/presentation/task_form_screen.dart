import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../member/data/member_role.dart';
import '../data/organization_task.dart';
import '../data/task_repository.dart';

class TaskFormScreen extends StatefulWidget {
  final String organizationId;
  final MemberRole role;
  final String? divisionId;
  final OrganizationTask? task;

  const TaskFormScreen({
    super.key,
    required this.organizationId,
    required this.role,
    this.divisionId,
    this.task,
  });

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = TaskRepository();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  List<TaskAssignee> _assignees = [];

  String? _selectedUid;
  TaskPriority _priority = TaskPriority.medium;
  DateTime? _deadline;

  bool _loadingMembers = true;
  bool _saving = false;

  String? _memberError;

  bool get _isEditing => widget.task != null;

  static const _primary = Color(0xFF6D28D9);
  static const _background = Color(0xFFF8FAFC);
  static const _border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.task?.title ?? '',
    );

    _descriptionController = TextEditingController(
      text: widget.task?.description ?? '',
    );

    _priority = widget.task?.priority ?? TaskPriority.medium;

    _deadline = widget.task?.deadline;
    _selectedUid = widget.task?.assigneeId;

    _loadMembers();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loadingMembers = true;
      _memberError = null;
    });

    try {
      final members = await _repository.getAssignees(
        organizationId: widget.organizationId,
        role: widget.role,
        divisionId: widget.divisionId,
      );

      if (!mounted) return;

      setState(() {
        _assignees = members;

        if (!members.any(
          (member) => member.uid == _selectedUid,
        )) {
          _selectedUid = null;
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _memberError = 'Gagal memuat daftar anggota.';
      });
    } finally {
      if (mounted) {
        setState(() => _loadingMembers = false);
      }
    }
  }

  String _formatDate(DateTime date) {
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

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih tenggat waktu',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (selected == null || !mounted) return;

    setState(() {
      _deadline = DateTime(
        selected.year,
        selected.month,
        selected.day,
        23,
        59,
        59,
      );
    });
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFB91C1C),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _save() async {
    if (_saving || _loadingMembers) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final matches = _assignees.where(
      (member) => member.uid == _selectedUid,
    );

    if (matches.isEmpty) {
      _showError('Pilih penerima tugas.');
      return;
    }

    final assignee = matches.first;

    FocusScope.of(context).unfocus();

    setState(() => _saving = true);

    try {
      if (_isEditing) {
        await _repository.updateTask(
          organizationId: widget.organizationId,
          taskId: widget.task!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          assignee: assignee,
          priority: _priority,
          deadline: _deadline,
        );
      } else {
        await _repository.createTask(
          organizationId: widget.organizationId,
          title: _titleController.text,
          description: _descriptionController.text,
          assignee: assignee,
          priority: _priority,
          deadline: _deadline,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      _showError(
        e.code == 'permission-denied'
            ? 'Kamu tidak memiliki izin menyimpan tugas.'
            : 'Gagal menyimpan tugas: ${e.code}',
      );
    } catch (e) {
      _showError('Gagal menyimpan tugas: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return const Color(0xFF059669);
      case TaskPriority.medium:
        return const Color(0xFFD97706);
      case TaskPriority.high:
        return const Color(0xFFDC2626);
    }
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }

  Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _hero() {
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
            Icons.assignment_add,
            color: Colors.white,
            size: 38,
          ),
          const SizedBox(height: 18),
          Text(
            _isEditing ? 'Perbarui Tugas' : 'Buat Tugas Baru',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tentukan pekerjaan, penanggung jawab, '
            'dan tenggat waktu.',
            style: TextStyle(
              color: Color(0xFFEDE9FE),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskDetails() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Judul Tugas'),
          TextFormField(
            controller: _titleController,
            enabled: !_saving,
            maxLength: 150,
            decoration: const InputDecoration(
              hintText: 'Contoh: Membuat proposal',
              prefixIcon: Icon(Icons.title),
            ),
            validator: (value) {
              final title = value?.trim() ?? '';

              if (title.length < 3 || title.length > 150) {
                return 'Judul harus 3–150 karakter.';
              }

              return null;
            },
          ),
          const SizedBox(height: 20),
          _label('Deskripsi'),
          TextFormField(
            controller: _descriptionController,
            enabled: !_saving,
            maxLength: 2000,
            minLines: 4,
            maxLines: 7,
            decoration: const InputDecoration(
              hintText: 'Jelaskan pekerjaan yang diberikan...',
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignment() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Penanggung Jawab',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang daftar anggota',
                onPressed: _saving || _loadingMembers ? null : _loadMembers,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingMembers)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_memberError != null)
            Column(
              children: [
                Text(_memberError!),
                TextButton(
                  onPressed: _loadMembers,
                  child: const Text('Coba Lagi'),
                ),
              ],
            )
          else if (_assignees.isEmpty)
            const Text(
              'Tidak ada anggota yang tersedia.',
            )
          else ...[
            DropdownButtonFormField<String>(
              key: ValueKey(
                '${_assignees.length}-$_selectedUid',
              ),
              initialValue: _selectedUid,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
                labelText: 'Berikan tugas kepada',
              ),
              items: _assignees.map((member) {
                return DropdownMenuItem<String>(
                  value: member.uid,
                  child: Text(
                    member.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      setState(() => _selectedUid = value);
                    },
              validator: (value) {
                if (value == null) {
                  return 'Pilih penerima tugas.';
                }

                return null;
              },
            ),
            const SizedBox(height: 12),
            Text(
              '${_assignees.length} pengguna tersedia',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
            if (_assignees.length == 1) ...[
              const SizedBox(height: 12),
              const Text(
                'Belum ada penerima lain yang tersedia. '
                'Tambahkan anggota melalui menu '
                'Kelola Anggota atau muat ulang daftar.',
                style: TextStyle(
                  color: Color(0xFFD97706),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _priorityAndDeadline() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Tingkat Prioritas'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: TaskPriority.values.map((priority) {
              final color = _priorityColor(priority);

              return ChoiceChip(
                avatar: Icon(
                  Icons.flag_rounded,
                  size: 17,
                  color: color,
                ),
                label: Text(priority.label),
                selected: _priority == priority,
                selectedColor: color.withAlpha(25),
                onSelected: _saving
                    ? null
                    : (_) {
                        setState(() => _priority = priority);
                      },
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          _label('Tenggat Waktu'),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickDeadline,
            icon: const Icon(Icons.calendar_month),
            label: Text(
              _deadline == null ? 'Pilih Tanggal' : _formatDate(_deadline!),
            ),
          ),
          if (_deadline != null)
            TextButton(
              onPressed: _saving
                  ? null
                  : () {
                      setState(() => _deadline = null);
                    },
              child: const Text('Hapus Tenggat'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          title: Text(
            _isEditing ? 'Ubah Tugas' : 'Tambah Tugas',
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 850,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _hero(),
                      const SizedBox(height: 24),
                      _taskDetails(),
                      const SizedBox(height: 18),
                      _assignment(),
                      const SizedBox(height: 18),
                      _priorityAndDeadline(),
                      const SizedBox(height: 28),
                      SizedBox(
                        height: 56,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _primary,
                          ),
                          onPressed:
                              _saving || _loadingMembers || _assignees.isEmpty
                                  ? null
                                  : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check),
                          label: Text(
                            _saving
                                ? 'Menyimpan...'
                                : _isEditing
                                    ? 'Simpan Perubahan'
                                    : 'Tambah Tugas',
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'ORVIA — Kelola pekerjaan lebih mudah.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
