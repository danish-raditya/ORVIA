import 'package:cloud_firestore/cloud_firestore.dart';

import 'member_record.dart';

class MemberRecordRepository {
  final FirebaseFirestore _firestore;

  MemberRecordRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _records(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('member_records');
  }

  CollectionReference<Map<String, dynamic>> _divisions(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('divisions');
  }

  Stream<List<MemberRecord>> watchRecords(
    String organizationId,
  ) {
    return _records(organizationId).snapshots().map((snapshot) {
      final records = snapshot.docs.map(MemberRecord.fromFirestore).toList();

      records.sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );

      return records;
    });
  }

  void _validate({
    required String fullName,
    required String nim,
    required String role,
    String? divisionId,
  }) {
    if (fullName.trim().length < 3 || fullName.trim().length > 100) {
      throw ArgumentError(
        'Nama harus terdiri dari 3–100 karakter.',
      );
    }

    if (!RegExp(r'^[0-9]{3,30}$').hasMatch(nim.trim())) {
      throw ArgumentError(
        'NIM harus terdiri dari 3–30 angka.',
      );
    }

    if (!['member', 'coordinator'].contains(role)) {
      throw ArgumentError('Jabatan tidak valid.');
    }

    if (divisionId != null &&
        (divisionId.isEmpty || divisionId.contains('/'))) {
      throw ArgumentError('Divisi tidak valid.');
    }
  }

  Future<void> createMember({
    required String organizationId,
    required String fullName,
    required String nim,
    required String role,
    String? divisionId,
  }) async {
    _validate(
      fullName: fullName,
      nim: nim,
      role: role,
      divisionId: divisionId,
    );

    final cleanNim = nim.trim();

    // ID dibuat otomatis berdasarkan NIM yang unik
    // dalam satu organisasi.
    final reference = _records(organizationId).doc('record_$cleanNim');

    await _firestore.runTransaction<void>(
      (transaction) async {
        final existing = await transaction.get(reference);

        if (existing.exists) {
          throw StateError(
            'Anggota dengan NIM tersebut sudah ada.',
          );
        }

        if (divisionId != null) {
          final division = await transaction.get(
            _divisions(organizationId).doc(divisionId),
          );

          if (!division.exists) {
            throw StateError('Divisi tidak ditemukan.');
          }
        }

        final member = MemberRecord(
          id: reference.id,
          fullName: fullName.trim(),
          nim: cleanNim,
          role: role,
          divisionId: divisionId,
        );

        transaction.set(
          reference,
          member.toCreateMap(),
        );
      },
    );
  }

  Future<void> updateMember({
    required String organizationId,
    required String memberId,
    required String fullName,
    required String nim,
    required String role,
    String? divisionId,
  }) async {
    _validate(
      fullName: fullName,
      nim: nim,
      role: role,
      divisionId: divisionId,
    );

    final reference = _records(organizationId).doc(memberId);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final existing = await transaction.get(reference);

        final data = existing.data();

        if (data == null) {
          throw StateError('Anggota tidak ditemukan.');
        }

        if (data['nim'] != nim.trim()) {
          throw StateError(
            'NIM tidak dapat diubah pada tahap ini.',
          );
        }

        if (divisionId != null) {
          final division = await transaction.get(
            _divisions(organizationId).doc(divisionId),
          );

          if (!division.exists) {
            throw StateError('Divisi tidak ditemukan.');
          }
        }

        transaction.update(reference, {
          'fullName': fullName.trim(),
          'role': role,
          'divisionId': divisionId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }
}
