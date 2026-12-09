
import 'package:flutter/material.dart';
import '../data/organization_repository.dart';

class CreateOrganizationScreen extends StatefulWidget {
  const CreateOrganizationScreen({super.key});

  @override
  State<CreateOrganizationScreen> createState() =>
      _CreateOrganizationScreenState();
}

class _CreateOrganizationScreenState
    extends State<CreateOrganizationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController =
  TextEditingController();

  final _repository = OrganizationRepository();

  bool _isLoading = false;

  static const _primary = Color(0xFF6D28D9);

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_isLoading) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    try {
      final id = await _repository.createOrganization(
        name: _nameController.text,
        description: _descriptionController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, id);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Organisasi gagal dibuat. '
                'Periksa koneksi dan akses database.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text('New Workspace'),
          centerTitle: false,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 480,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(28),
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
                          borderRadius:
                          BorderRadius.circular(28),
                        ),
                        child: const Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.apartment_rounded,
                              size: 44,
                              color: Colors.white,
                            ),
                            SizedBox(height: 24),
                            Text(
                              'Build something\ngreat together.',
                              style: TextStyle(
                                fontSize: 29,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Create a space where your '
                                  'team can thrive.',
                              style: TextStyle(
                                color: Color(0xFFEDE9FE),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      const Text(
                        'Organization details',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 24),

                      TextFormField(
                        controller: _nameController,
                        enabled: !_isLoading,
                        maxLength: 100,
                        textCapitalization:
                        TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Organization name',
                          hintText: 'Contoh: HMIF UIN Malang',
                          prefixIcon: Icon(
                            Icons.business_outlined,
                          ),
                        ),
                        validator: (value) {
                          final name = value?.trim() ?? '';

                          if (name.length < 3 ||
                              name.length > 100) {
                            return 'Gunakan 3–100 karakter.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _descriptionController,
                        enabled: !_isLoading,
                        maxLength: 500,
                        minLines: 4,
                        maxLines: 6,
                        textCapitalization:
                        TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText:
                          'Ceritakan tentang organisasi...',
                          alignLabelWithHint: true,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FE),
                          borderRadius:
                          BorderRadius.circular(16),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.admin_panel_settings_outlined,
                              color: _primary,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Kamu akan menjadi administrator '
                                    'organisasi ini.',
                                style: TextStyle(
                                  color: _primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      SizedBox(
                        height: 56,
                        child: FilledButton.icon(
                          onPressed:
                          _isLoading ? null : _create,
                          icon: _isLoading
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child:
                            CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                              : const Icon(
                            Icons.arrow_forward_rounded,
                          ),
                          label: Text(
                            _isLoading
                                ? 'Creating workspace...'
                                : 'Create Workspace',
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'One team. One workspace.',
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
