import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountLinkRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AccountLinkRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Future<void> linkAccount({
    required String organizationId,
    required String recordId,
    required String accountUid,
  }) async {
    final admin = _auth.currentUser;
    final uid = accountUid.trim();

    if (admin == null || admin.isAnonymous) {
      throw StateError('Silakan masuk terlebih dahulu.');
    }

    if (uid.isEmpty || uid.length > 128 || uid.contains('/')) {
      throw ArgumentError('ID akun tidak valid.');
    }

    if (uid == admin.uid) {
      throw ArgumentError(
        'Akun admin tidak dapat dihubungkan '
        'sebagai anggota lain.',
      );
    }

    final organization =
        _firestore.collection('organizations').doc(organizationId);

    final recordRef = organization.collection('member_records').doc(recordId);

    final memberRef = organization.collection('members').doc(uid);

    final linkRef = organization.collection('account_links').doc(uid);

    final indexRef = _firestore
        .collection('memberships')
        .doc(uid)
        .collection('organizations')
        .doc(organizationId);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final recordSnapshot = await transaction.get(recordRef);

        final memberSnapshot = await transaction.get(memberRef);

        final linkSnapshot = await transaction.get(linkRef);

        final record = recordSnapshot.data();

        if (record == null) {
          throw StateError(
            'Data anggota tidak ditemukan.',
          );
        }

        if (record['linkedUid'] != null) {
          throw StateError(
            'Anggota sudah memiliki akun terhubung.',
          );
        }

        if (linkSnapshot.exists) {
          throw StateError(
            'Akun sudah terhubung dengan anggota lain.',
          );
        }

        final role = record['role'] as String;
        final name = record['fullName'] as String;
        final divisionId = record['divisionId'] as String?;

        if (!['member', 'coordinator'].contains(role)) {
          throw StateError('Jabatan tidak valid.');
        }

        if (memberSnapshot.exists) {
          final member = memberSnapshot.data()!;

          if (member['role'] != role || member['divisionId'] != divisionId) {
            throw StateError(
              'Jabatan atau divisi akun tidak sesuai '
              'dengan data anggota.',
            );
          }
        } else {
          transaction.set(memberRef, {
            'uid': uid,
            'fullName': name,
            'role': role,
            'divisionId': divisionId,
            'joinedAt': FieldValue.serverTimestamp(),
          });

          transaction.set(indexRef, {
            'organizationId': organizationId,
            'joinedAt': FieldValue.serverTimestamp(),
          });
        }

        transaction.set(linkRef, {
          'recordId': recordId,
          'linkedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(recordRef, {
          'linkedUid': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }
}
