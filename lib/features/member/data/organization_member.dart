import 'package:cloud_firestore/cloud_firestore.dart';

import 'member_role.dart';

class OrganizationMember {
  final String uid;
  final String? fullName;
  final MemberRole role;
  final String? divisionId;
  final DateTime? joinedAt;

  const OrganizationMember({
    required this.uid,
    required this.role,
    this.fullName,
    this.divisionId,
    this.joinedAt,
  });

  factory OrganizationMember.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Data anggota tidak ditemukan.');
    }

    return OrganizationMember(
      uid: document.id,
      fullName: data['fullName'] as String?,
      role: MemberRole.fromValue(
        data['role'] as String,
      ),
      divisionId: data['divisionId'] as String?,
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get shortUid {
    return uid.length > 8 ? uid.substring(0, 8) : uid;
  }

  String get roleLabel {
    switch (role) {
      case MemberRole.admin:
        return 'Admin';

      case MemberRole.coordinator:
        return 'Koordinator';

      case MemberRole.member:
        return 'Anggota';
    }
  }

  String get displayName {
    final name = fullName?.trim() ?? '';

    if (name.isNotEmpty) {
      return name;
    }

    return '$roleLabel - $shortUid';
  }

  String get initials {
    final parts = displayName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList();

    if (parts.isEmpty) {
      return 'OR';
    }

    return parts.map((part) => part[0].toUpperCase()).join();
  }

  String get divisionLabel {
    final division = divisionId;

    if (division == null || division.isEmpty) {
      return 'Belum memiliki divisi';
    }

    return division
        .split('-')
        .where((word) => word.isNotEmpty)
        .map(
          (word) => '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  bool get isAdmin => role == MemberRole.admin;

  bool get isCoordinator => role == MemberRole.coordinator;

  bool get isMember => role == MemberRole.member;
}
