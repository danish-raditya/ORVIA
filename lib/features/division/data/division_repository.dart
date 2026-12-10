import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'division_model.dart';

class DivisionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUid {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Silakan masuk terlebih dahulu.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _divisions(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('divisions');
  }

  CollectionReference<Map<String, dynamic>> _members(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('members');
  }

  Stream<List<DivisionModel>> watchDivisions(
    String organizationId,
  ) {
    return _divisions(organizationId).orderBy('name').snapshots().map(
          (snapshot) => snapshot.docs.map(DivisionModel.fromFirestore).toList(),
        );
  }

  void _validate(
    String name,
    String description,
  ) {
    if (name.trim().length < 3 || name.trim().length > 100) {
      throw ArgumentError(
        'Nama divisi harus 3–100 karakter.',
      );
    }

    if (description.trim().length > 500) {
      throw ArgumentError(
        'Deskripsi maksimal 500 karakter.',
      );
    }
  }

  Future<void> createDivision({
    required String organizationId,
    required String name,
    required String description,
  }) async {
    _validate(name, description);

    final ref = _divisions(organizationId).doc();

    final division = DivisionModel(
      id: ref.id,
      name: name.trim(),
      description: description.trim(),
      createdBy: currentUid,
    );

    await ref.set(division.toCreateMap());
  }

  Future<void> updateDivision({
    required String organizationId,
    required String divisionId,
    required String name,
    required String description,
  }) async {
    _validate(name, description);

    await _divisions(organizationId).doc(divisionId).update({
      'name': name.trim(),
      'description': description.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> assignMember({
    required String organizationId,
    required String divisionId,
    required String memberUid,
  }) async {
    if (divisionId.isEmpty ||
        memberUid.isEmpty ||
        divisionId.contains('/') ||
        memberUid.contains('/')) {
      throw ArgumentError('Data anggota atau divisi tidak valid.');
    }

    final divisionRef = _divisions(organizationId).doc(divisionId);

    final memberRef = _members(organizationId).doc(memberUid);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final division = await transaction.get(
          divisionRef,
        );

        final member = await transaction.get(
          memberRef,
        );

        if (!division.exists) {
          throw StateError('Divisi tidak ditemukan.');
        }

        final data = member.data();

        if (data == null) {
          throw StateError('Anggota tidak ditemukan.');
        }

        if (data['role'] == 'admin') {
          throw StateError(
            'Admin tidak perlu ditempatkan dalam divisi.',
          );
        }

        await Future<void>.value();

        transaction.update(memberRef, {
          'divisionId': divisionId,
        });
      },
    );
  }
}
