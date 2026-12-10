import 'package:flutter/material.dart';

import '../../organization/data/organization_model.dart';
import '../../organization/data/organization_repository.dart';
import 'task_board_screen.dart';

class TaskWorkspaceScreen extends StatefulWidget {
  const TaskWorkspaceScreen({super.key});

  @override
  State<TaskWorkspaceScreen> createState() => _TaskWorkspaceScreenState();
}

class _TaskWorkspaceScreenState extends State<TaskWorkspaceScreen> {
  final _repository = OrganizationRepository();

  late Stream<List<String>> _workspaceStream;

  static const _primary = Color(0xFF6D28D9);

  @override
  void initState() {
    super.initState();

    _workspaceStream = _repository.watchOrganizationIds();
  }

  void _retry() {
    setState(() {
      _workspaceStream = _repository.watchOrganizationIds();
    });
  }

  void _openTasks(String organizationId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskBoardScreen(
          organizationId: organizationId,
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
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
        borderRadius: BorderRadius.circular(28),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.assignment_turned_in_outlined,
            color: Colors.white,
            size: 40,
          ),
          SizedBox(height: 20),
          Text(
            'Kelola tugas dengan mudah.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Organize your work, track your progress, '
            'and achieve more together.',
            style: TextStyle(
              color: Color(0xFFEDE9FE),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: const Column(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: Color(0xFFEDE9FE),
            child: Icon(
              Icons.assignment_outlined,
              color: _primary,
              size: 40,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Belum ada organisasi.',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Buat atau bergabung dengan organisasi '
            'melalui menu Workspace untuk mulai '
            'mengelola tugas.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 1000,
        ),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Tugas Saya',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Fokus pada tugas penting.',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 26),
            _buildHero(),
            const SizedBox(height: 32),
            const Text(
              'Organisasi Saya',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih organisasi untuk membuka task board.',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            StreamBuilder<List<String>>(
              stream: _workspaceStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        color: Color(0xFF64748B),
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Gagal memuat workspace.',
                      ),
                      TextButton(
                        onPressed: _retry,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final ids = snapshot.data ?? [];

                if (ids.isEmpty) {
                  return _buildEmptyState();
                }

                return Column(
                  children: [
                    for (final id in ids)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: 16,
                        ),
                        child: _TaskWorkspaceCard(
                          key: ValueKey(id),
                          organizationId: id,
                          repository: _repository,
                          onTap: () => _openTasks(id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskWorkspaceCard extends StatefulWidget {
  final String organizationId;
  final OrganizationRepository repository;
  final VoidCallback onTap;

  const _TaskWorkspaceCard({
    super.key,
    required this.organizationId,
    required this.repository,
    required this.onTap,
  });

  @override
  State<_TaskWorkspaceCard> createState() => _TaskWorkspaceCardState();
}

class _TaskWorkspaceCardState extends State<_TaskWorkspaceCard> {
  late final Stream<OrganizationModel> _stream;

  @override
  void initState() {
    super.initState();

    _stream = widget.repository.watchOrganization(
      widget.organizationId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationModel>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.error_outline),
              title: Text('Workspace tidak tersedia'),
            ),
          );
        }

        final organization = snapshot.data;

        if (organization == null) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(
              color: Color(0xFFE2E8F0),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      organization.initials,
                      style: const TextStyle(
                        color: Color(0xFF6D28D9),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          organization.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Buka daftar tugas',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Color(0xFF6D28D9),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
