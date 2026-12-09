import 'package:flutter/material.dart';

/// Role yang tersedia dalam sistem kepanitiaan / organisasi mahasiswa internasional.
enum UserRole {
  /// Project Director / Executive Lead (Ketua Pelaksana / BPH) - Akses Penuh.
  admin,

  /// Track Lead / Division Coordinator (Koordinator Divisi) - Manajemen Task Divisi.
  coordinator,

  /// Field Contributor / Task Assignee (Anggota / Staff) - Eksekusi Task.
  member,
}

extension UserRoleExtension on UserRole {
  /// Label Bahasa Indonesia
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Ketua / Project Director';
      case UserRole.coordinator:
        return 'Koordinator / Division Lead';
      case UserRole.member:
        return 'Anggota / Contributor';
    }
  }

  /// Label Internasional (English)
  String get internationalLabel {
    switch (this) {
      case UserRole.admin:
        return 'Project Director (Executive)';
      case UserRole.coordinator:
        return 'Division Lead (Tactical)';
      case UserRole.member:
        return 'Field Contributor (Operational)';
    }
  }

  String get shortLabel {
    switch (this) {
      case UserRole.admin:
        return 'Director';
      case UserRole.coordinator:
        return 'Koordinator';
      case UserRole.member:
        return 'Staff / Member';
    }
  }

  String get description {
    switch (this) {
      case UserRole.admin:
        return 'Kendali strategis: Otoritas penuh membuat program kerja, mengelola kegiatan, dan tata kelola sistem.';
      case UserRole.coordinator:
        return 'Kendali taktis: Mengalokasikan work package (task), mengatur deadline, dan memonitor divisi.';
      case UserRole.member:
        return 'Kendali operasional: Fokus mengeksekusi tugas lapangan dan memperbarui status progres pengerjaan.';
    }
  }

  /// Warna tema aksen role bergradasi ungu-violet
  Color get color {
    switch (this) {
      case UserRole.admin:
        return const Color(0xFF6D28D9); // Deep Royal Violet (Executive)
      case UserRole.coordinator:
        return const Color(0xFF4F46E5); // Indigo Violet (Lead)
      case UserRole.member:
        return const Color(0xFF9333EA); // Electric Purple (Contributor)
    }
  }

  Color get secondaryColor {
    switch (this) {
      case UserRole.admin:
        return const Color(0xFF4C1D95);
      case UserRole.coordinator:
        return const Color(0xFF3730A3);
      case UserRole.member:
        return const Color(0xFF7E22CE);
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.admin:
        return Icons.workspace_premium_rounded;
      case UserRole.coordinator:
        return Icons.hub_rounded;
      case UserRole.member:
        return Icons.assignment_ind_rounded;
    }
  }

  // Hak Akses (Permissions)
  bool get canManageActivities => this == UserRole.admin;
  bool get canCreateTask =>
      this == UserRole.admin || this == UserRole.coordinator;
  bool get canEditTask =>
      this == UserRole.admin || this == UserRole.coordinator;
  bool get canDeleteTask =>
      this == UserRole.admin || this == UserRole.coordinator;
  bool get canUpdateTaskStatus =>
      true; // Seluruh anggota bisa mengupdate status
  bool get canResetData => this == UserRole.admin;
}

class User {
  final String id;
  final String username;
  final String name;
  final String email;
  final UserRole role;
  final String division;
  final String nim;

  const User({
    required this.id,
    required this.username,
    required this.name,
    required this.email,
    required this.role,
    required this.division,
    required this.nim,
  });

  User copyWith({
    String? id,
    String? username,
    String? name,
    String? email,
    UserRole? role,
    String? division,
    String? nim,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      division: division ?? this.division,
      nim: nim ?? this.nim,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'name': name,
        'email': email,
        'role': role.name,
        'division': division,
        'nim': nim,
      };

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        username: json['username'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        role: UserRole.values.firstWhere(
          (r) => r.name == json['role'],
          orElse: () => UserRole.member,
        ),
        division: (json['division'] as String?) ?? 'Anggota Organisasi',
        nim: (json['nim'] as String?) ?? '-',
      );
}
