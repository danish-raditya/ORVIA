import 'package:cloud_firestore/cloud_firestore.dart';

class DivisionModel {
  final String id;
  final String name;
  final String description;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DivisionModel({
    required this.id,
    required this.name,
    required this.description,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory DivisionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Divisi tidak ditemukan.');
    }

    return DivisionModel(
      id: document.id,
      name: data['name'] as String,
      description: data['description'] as String,
      createdBy: data['createdBy'] as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get initials {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);

    return words.map((word) => word[0].toUpperCase()).join();
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'name': name,
      'description': description,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
