import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/activity.dart';

class ActivityFormScreen extends StatefulWidget {
  final Activity? initialActivity;

  const ActivityFormScreen({super.key, this.initialActivity});

  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late DateTime _selectedEventDate;

  bool get _isEditing => widget.initialActivity != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialActivity?.name ?? '');
    _descriptionController =
        TextEditingController(text: widget.initialActivity?.description ?? '');
    _selectedEventDate = widget.initialActivity?.eventDate ??
        DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickEventDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedEventDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedEventDate = picked;
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final result = Activity(
      id: widget.initialActivity?.id ??
          'act-${now.microsecondsSinceEpoch.toString()}',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      eventDate: _selectedEventDate,
      createdAt: widget.initialActivity?.createdAt ?? now,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('EEEE, dd MMMM yyyy').format(_selectedEventDate);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Kegiatan' : 'Tambah Kegiatan Baru'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kegiatan / Program Kerja *',
                hintText: 'Contoh: Seminar Nasional Himpunan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.workspaces_outline),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama kegiatan wajib diisi dan tidak boleh kosong.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Singkat (Opsional)',
                hintText: 'Tuliskan tujuan atau catatan umum kegiatan...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _pickEventDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal Pelaksanaan',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formattedDate),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Kegiatan'),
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
