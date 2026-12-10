import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../member/data/member_role.dart';
import '../../organization/data/organization_model.dart';
import '../../organization/data/organization_repository.dart';

import 'roles/admin_dashboard.dart';
import 'roles/coordinator_dashboard.dart';
import 'roles/member_dashboard.dart';

class OrganizationRoleGate extends StatefulWidget {
  final String organizationId;

  const OrganizationRoleGate({
    super.key,
    required this.organizationId,
  });

  @override
  State<OrganizationRoleGate> createState() => _OrganizationRoleGateState();
}

class _OrganizationRoleGateState extends State<OrganizationRoleGate> {
  final OrganizationRepository _repository = OrganizationRepository();

  late Stream<OrganizationModel> _organizationStream;
  late Stream<MemberRole> _roleStream;
  late final Stream<User?> _authStream;

  late final String? _initialUid;

  @override
  void initState() {
    super.initState();

    _initialUid = FirebaseAuth.instance.currentUser?.uid;
    _authStream = FirebaseAuth.instance.authStateChanges();

    if (_initialUid != null) {
      _initializeStreams();
    }
  }

  void _initializeStreams() {
    _organizationStream = _repository.watchOrganization(
      widget.organizationId,
    );

    _roleStream = _repository.watchMyRole(
      widget.organizationId,
    );
  }

  void _retry() {
    if (FirebaseAuth.instance.currentUser?.uid != _initialUid) {
      return;
    }

    if (_initialUid == null) return;

    setState(() {
      _initializeStreams();
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return _buildError(
            'Sesi pengguna gagal dimuat.',
            canRetry: false,
          );
        }

        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return _buildLoading();
        }

        final user = authSnapshot.data;

        if (user == null || user.uid != _initialUid || _initialUid == null) {
          return _buildError(
            'Sesi telah berubah. Silakan kembali.',
            canRetry: false,
          );
        }

        return StreamBuilder<MemberRole>(
          stream: _roleStream,
          builder: (context, roleSnapshot) {
            if (roleSnapshot.hasError) {
              return _buildError(
                'Keanggotaan tidak tersedia atau '
                'akses organisasi telah ditolak.',
              );
            }

            if (roleSnapshot.connectionState == ConnectionState.waiting ||
                !roleSnapshot.hasData) {
              return _buildLoading();
            }

            final role = roleSnapshot.data!;

            return StreamBuilder<OrganizationModel>(
              stream: _organizationStream,
              builder: (context, orgSnapshot) {
                if (orgSnapshot.hasError) {
                  return _buildError(
                    'Organisasi gagal dimuat.',
                  );
                }

                if (orgSnapshot.connectionState == ConnectionState.waiting ||
                    !orgSnapshot.hasData) {
                  return _buildLoading();
                }

                final organization = orgSnapshot.data!;

                switch (role) {
                  case MemberRole.admin:
                    return AdminDashboard(
                      organization: organization,
                    );

                  case MemberRole.coordinator:
                    return CoordinatorDashboard(
                      organization: organization,
                    );

                  case MemberRole.member:
                    return MemberDashboard(
                      organization: organization,
                    );
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildLoading() {
    return const Scaffold(
      backgroundColor: Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFFEDE9FE),
                child: Icon(
                  Icons.layers_rounded,
                  color: Color(0xFF6D28D9),
                  size: 42,
                ),
              ),
              SizedBox(height: 24),
              Text(
                'orvia.',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 24),
              CircularProgressIndicator(),
              SizedBox(height: 18),
              Text(
                'Menyiapkan dashboard organisasi...',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError(
    String message, {
    bool canRetry = true,
  }) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Workspace'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 45,
                backgroundColor: Color(0xFFFEE2E2),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: Color(0xFFDC2626),
                  size: 44,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Workspace unavailable',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (canRetry)
                FilledButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              TextButton(
                onPressed: () {
                  Navigator.maybePop(context);
                },
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
