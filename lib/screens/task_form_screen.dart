import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../logic/task_scheduler.dart';
import '../models/task.dart';

class TaskFormScreen extends StatefulWidget {
  final String activityId;
  final TaskItem? initialTask;
  final List<TaskItem> siblingTasks;

  const TaskFormScreen({
    super.key,
    required this.activityId,
    this.initialTask,
    this.siblingTasks = const [],
  });

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final TextEditingController _assigneeController;

  DateTime? _selectedDeadline;
  late TaskPriority _selectedPriority;
  late TaskStatus _selectedStatus;
  late Set<String> _selectedDependencies;

  bool get _isEditing => widget.initialTask != null;

  bool _wouldCreateCycle(String dependencyId, {required bool selected}) {
    final initial = widget.initialTask;
    if (initial == null) return false;
    final proposed = <String>{..._selectedDependencies};
    if (selected) {
      proposed.add(dependencyId);
    } else {
      proposed.remove(dependencyId);
    }
    return wouldCreateCycle(widget.siblingTasks, initial.id, proposed);
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTask;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _noteController = TextEditingController(text: initial?.note ?? '');
    _assigneeController = TextEditingController(text: initial?.assignee ?? '');
    _selectedDeadline = initial?.deadline;
    _selectedPriority = initial?.priority ?? TaskPriority.medium;
    _selectedStatus = initial?.status ?? TaskStatus.notStarted;
    _selectedDependencies = {...?initial?.dependsOn};
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    _assigneeController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadlineDateTime() async {
    final now = DateTime.now();
    final initialDate = _selectedDeadline ?? now.add(const Duration(days: 1));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (pickedTime == null) return;

    setState(() {
      _selectedDeadline = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final assigneeText = _assigneeController.text.trim();

    final result = TaskItem(
      id: widget.initialTask?.id ??
          'tsk-${now.microsecondsSinceEpoch.toString()}',
      activityId: widget.activityId,
      title: _titleController.text.trim(),
      note: _noteController.text.trim(),
      assignee: assigneeText.isEmpty ? null : assigneeText,
      deadline: _selectedDeadline,
      priority: _selectedPriority,
      status: _selectedStatus,
      dependsOn: _selectedDependencies.toList()..sort(),
      revision: widget.initialTask?.revision ?? 1,
      completedAt: widget.initialTask?.completedAt,
      createdAt: widget.initialTask?.createdAt ?? now,
      updatedAt: now,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final deadlineText = _selectedDeadline == null
        ? 'Belum diatur (Ketuk untuk memilih tanggal & jam)'
        : DateFormat('dd MMM yyyy • HH:mm').format(_selectedDeadline!);

    final candidates = widget.siblingTasks
        .where((task) => task.id != widget.initialTask?.id)
        .toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Task' : 'Tambah Task Baru'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul Task *',
                hintText: 'Contoh: Menyusun proposal kegiatan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.task_alt_outlined),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Judul task wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _assigneeController,
              decoration: const InputDecoration(
                labelText: 'Penanggung Jawab / Divisi (Opsional)',
                hintText: 'Contoh: Divisi Humas / Budi',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan Tambahan (Opsional)',
                hintText: 'Rincian teknis atau tautan dokumen...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.subject_outlined),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _pickDeadlineDateTime,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Deadline (Tanggal & Jam)',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.alarm_outlined),
                  suffixIcon: _selectedDeadline != null
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          tooltip: 'Hapus Deadline',
                          onPressed: () {
                            setState(() {
                              _selectedDeadline = null;
                            });
                          },
                        )
                      : null,
                ),
                child: Text(deadlineText),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.account_tree_outlined,
                          size: 18, color: Color(0xFF6D28D9)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Prasyarat / Dependensi Task',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF1E1B4B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Task ini baru dapat dimulai setelah seluruh prasyarat '
                    'berstatus selesai. Pilihan yang akan membentuk siklus '
                    'dinonaktifkan.',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 10),
                  if (candidates.isEmpty)
                    const Text(
                      'Belum ada task lain pada kegiatan ini.',
                      style: TextStyle(
                          fontSize: 11.5, color: Color(0xFF9CA3AF)),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: candidates.map((task) {
                        final selected =
                            _selectedDependencies.contains(task.id);
                        final disabled = !selected &&
                            _wouldCreateCycle(task.id, selected: true);
                        return FilterChip(
                          avatar: Icon(
                            task.status == TaskStatus.completed
                                ? Icons.check_circle_outline_rounded
                                : disabled
                                    ? Icons.block_rounded
                                    : Icons.radio_button_unchecked,
                            size: 15,
                          ),
                          label: Text(task.title),
                          selected: selected,
                          selectedColor: const Color(0xFFDDD6FE),
                          onSelected: disabled
                              ? null
                              : (value) {
                                  setState(() {
                                    if (value) {
                                      _selectedDependencies.add(task.id);
                                    } else {
                                      _selectedDependencies.remove(task.id);
                                    }
                                  });
                                },
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<TaskPriority>(
              initialValue: _selectedPriority,
              decoration: const InputDecoration(
                labelText: 'Tingkat Prioritas',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: TaskPriority.values
                  .map(
                    (p) => DropdownMenuItem(
                      value: p,
                      child: Text(p.label),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedPriority = val);
                }
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<TaskStatus>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status Pengerjaan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.pending_actions_outlined),
              ),
              items: TaskStatus.values
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(s.label),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedStatus = val);
                }
              },
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Task'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }
}
