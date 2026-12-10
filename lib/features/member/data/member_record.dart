import 'package:cloud_firestore/cloud_firestore.dart';

class MemberRecord {
  final String id;
  final String fullName;
  final String nim;
  final String role;
  final String? divisionId;
  final String? linkedUid;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MemberRecord({
    required this.id,
    required this.fullName,
    required this.nim,
    required this.role,
    this.divisionId,
    this.linkedUid,
    this.createdAt,
    this.updatedAt,
  });

  factory MemberRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Data anggota tidak ditemukan.');
    }

    return MemberRecord(
      id: document.id,
      fullName: data['fullName'] as String,
      nim: data['nim'] as String,
      role: data['role'] as String,
      divisionId: data['divisionId'] as String?,
      linkedUid: data['linkedUid'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get roleLabel {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'coordinator':
        return 'Koordinator';
      default:
        return 'Anggota';
    }
  }

  String get initials {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);

    return words.map((word) => word[0].toUpperCase()).join();
  }

  bool get hasAccount => linkedUid != null && linkedUid!.isNotEmpty;

  Map<String, dynamic> toCreateMap() {
    return {
      'fullName': fullName,
      'nim': nim,
      'role': role,
      'divisionId': divisionId,
      'linkedUid': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
