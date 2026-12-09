
import 'package:cloud_firestore/cloud_firestore.dart';

class OrganizationModel {
  final String id;
  final String name;
  final String description;
  final String ownerId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrganizationModel({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerId,
    this.createdAt,
    this.updatedAt,
  });

  factory OrganizationModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Organisasi tidak ditemukan.');
    }

    return OrganizationModel(
      id: document.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      createdAt:
      (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt:
      (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get initials {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) return 'O';

    if (words.length == 1) {
      return words.first[0].toUpperCase();
    }

    return '${words.first[0]}${words.last[0]}'
        .toUpperCase();
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'name': name,
      'description': description,
      'ownerId': ownerId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
