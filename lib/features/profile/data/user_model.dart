import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String nim;
  final String institution;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.nim = '',
    this.institution = '',
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;

    return UserModel(
      uid: document.id,
      fullName: data['fullName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      nim: data['nim'] as String? ?? '',
      institution: data['institution'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'nim': nim,
      'institution': institution,
      'photoUrl': photoUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  String get firstName {
    final name = fullName.trim();

    if (name.isEmpty) return 'User';

    return name.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final names = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();

    if (names.isEmpty) return 'U';

    final first = String.fromCharCode(
      names.first.runes.first,
    );

    if (names.length == 1) {
      return first.toUpperCase();
    }

    final last = String.fromCharCode(
      names.last.runes.first,
    );

    return '$first$last'.toUpperCase();
  }
}
