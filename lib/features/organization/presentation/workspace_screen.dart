import 'package:flutter/material.dart';
import '../../dashboard/presentation/organization_role_gate.dart';
import '../../member/data/member_role.dart';
import '../data/organization_model.dart';
import '../data/organization_repository.dart';
import 'create_organization_screen.dart';

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  final _repository = OrganizationRepository();

  late Stream<List<String>> _organizationsStream;

  static const _primary = Color(0xFF6D28D9);

  @override
  void initState() {
    super.initState();

    _organizationsStream = _repository.watchOrganizationIds();
  }

  Future<void> _createWorkspace() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateOrganizationScreen(),
      ),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Workspace berhasil dibuat!',
          ),
        ),
      );
    }
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 42,
            backgroundColor: Color(0xFFEDE9FE),
            child: Icon(
              Icons.groups_2_outlined,
              size: 42,
              color: _primary,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Your team starts here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Buat workspace pertama untuk '
            'mengelola organisasi dan timmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _createWorkspace,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create Organization'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _organizationCard(String organizationId) {
    return _OrganizationCard(
      key: ValueKey(organizationId),
      organizationId: organizationId,
      repository: _repository,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: _organizationsStream,
      builder: (context, snapshot) {
        final ids = snapshot.data ?? [];

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Workspaces',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Create organization',
                  onPressed: _createWorkspace,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'One place for all your organizations.',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 28),
            if (snapshot.hasError)
              Column(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gagal memuat workspace.',
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _organizationsStream =
                            _repository.watchOrganizationIds();
                      });
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              )
            else if (snapshot.connectionState == ConnectionState.waiting)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (ids.isEmpty)
              _buildEmptyState()
            else ...[
              Text(
                '${ids.length} ORGANIZATIONS',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              for (final id in ids)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _organizationCard(id),
                ),
            ],
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _createWorkspace,
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('New Organization'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Fitur bergabung melalui undangan '
              'akan tersedia pada tahap berikutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OrganizationCard extends StatefulWidget {
  final String organizationId;
  final OrganizationRepository repository;

  const _OrganizationCard({
    super.key,
    required this.organizationId,
    required this.repository,
  });

  @override
  State<_OrganizationCard> createState() => _OrganizationCardState();
}

class _OrganizationCardState extends State<_OrganizationCard> {
  late Stream<OrganizationModel> _organizationStream;
  late Stream<MemberRole> _roleStream;

  @override
  void initState() {
    super.initState();

    _organizationStream =
        widget.repository.watchOrganization(widget.organizationId);

    _roleStream = widget.repository.watchMyRole(widget.organizationId);
  }

  void _openWorkspace() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrganizationRoleGate(
          organizationId: widget.organizationId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrganizationModel>(
      stream: _organizationStream,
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
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF281348),
                Color(0xFF6D28D9),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0x33FFFFFF),
                    child: Text(
                      organization.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const Spacer(),
                  StreamBuilder<MemberRole>(
                    stream: _roleStream,
                    builder: (context, roleSnapshot) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          roleSnapshot.hasError
                              ? 'Role unavailable'
                              : roleSnapshot.data?.label ?? 'Loading...',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                organization.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                organization.description.isEmpty
                    ? 'Organization workspace'
                    : organization.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFEDE9FE),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              const Divider(
                color: Color(0x44FFFFFF),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Connected workspace',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _openWorkspace,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF6D28D9),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                  ),
                  label: const Text(
                    'Open Workspace',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
