import 'package:cloud_firestore/cloud_firestore.dart';

class OrganizationActivity {
  final String id;
  final String name;
  final String description;
  final String location;
  final String? divisionId;
  final DateTime startAt;
  final DateTime endAt;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrganizationActivity({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.startAt,
    required this.endAt,
    required this.createdBy,
    this.divisionId,
    this.createdAt,
    this.updatedAt,
  });

  factory OrganizationActivity.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Kegiatan tidak ditemukan.');
    }

    return OrganizationActivity(
      id: document.id,
      name: data['name'] as String,
      description: data['description'] as String,
      location: data['location'] as String,
      divisionId: data['divisionId'] as String?,
      startAt: (data['startAt'] as Timestamp).toDate(),
      endAt: (data['endAt'] as Timestamp).toDate(),
      createdBy: data['createdBy'] as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get status {
    final now = DateTime.now();

    if (!now.isBefore(endAt)) {
      return 'Selesai';
    }

    if (now.isBefore(startAt)) {
      return 'Akan Datang';
    }

    return 'Berlangsung';
  }

  bool get isUpcoming => DateTime.now().isBefore(startAt);

  bool get isFinished => !DateTime.now().isBefore(endAt);

  bool conflictsWith(
    OrganizationActivity other,
  ) {
    if (id == other.id) return false;

    return startAt.isBefore(other.endAt) && endAt.isAfter(other.startAt);
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'name': name,
      'description': description,
      'location': location,
      'divisionId': divisionId,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
