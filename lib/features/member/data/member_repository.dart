import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'member_role.dart';
import 'organization_member.dart';

class MemberRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  MemberRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get currentUid {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Silakan masuk terlebih dahulu.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _members(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('members');
  }

  DocumentReference<Map<String, dynamic>> _membershipIndex(
    String uid,
    String organizationId,
  ) {
    return _firestore
        .collection('memberships')
        .doc(uid)
        .collection('organizations')
        .doc(organizationId);
  }

  Stream<OrganizationMember?> watchMyMembership(
    String organizationId,
  ) {
    return _members(organizationId).doc(currentUid).snapshots().map((document) {
      if (!document.exists) {
        return null;
      }

      return OrganizationMember.fromFirestore(
        document,
      );
    });
  }

  Stream<List<OrganizationMember>> watchMembers(
    String organizationId,
  ) {
    return _members(organizationId).snapshots().map((snapshot) {
      final members =
          snapshot.docs.map(OrganizationMember.fromFirestore).toList();

      members.sort((a, b) {
        final roleComparison = a.role.index.compareTo(b.role.index);

        if (roleComparison != 0) {
          return roleComparison;
        }

        return a.displayName.compareTo(
          b.displayName,
        );
      });

      return members;
    });
  }

  Future<OrganizationMember?> getMember({
    required String organizationId,
    required String uid,
  }) async {
    final document = await _members(organizationId).doc(uid).get();

    if (!document.exists) {
      return null;
    }

    return OrganizationMember.fromFirestore(
      document,
    );
  }

  Future<void> addMember({
    required String organizationId,
    required String uid,
    required String fullName,
    required MemberRole role,
    String? divisionId,
  }) async {
    final cleanUid = uid.trim();
    final cleanName = fullName.trim();
    final cleanDivision = divisionId?.trim();

    if (cleanUid.isEmpty || cleanUid.length > 128 || cleanUid.contains('/')) {
      throw ArgumentError('UID pengguna tidak valid.');
    }

    if (cleanUid == currentUid) {
      throw ArgumentError(
        'Kamu sudah menjadi anggota organisasi.',
      );
    }

    if (cleanName.length < 3 || cleanName.length > 100) {
      throw ArgumentError(
        'Nama harus 3 sampai 100 karakter.',
      );
    }

    if (role == MemberRole.admin) {
      throw ArgumentError(
        'Penambahan admin baru belum diizinkan.',
      );
    }

    if (cleanDivision != null && cleanDivision.length > 100) {
      throw ArgumentError(
        'Nama divisi maksimal 100 karakter.',
      );
    }

    final myMembership = await getMember(
      organizationId: organizationId,
      uid: currentUid,
    );

    if (myMembership?.role != MemberRole.admin) {
      throw StateError(
        'Hanya admin yang dapat menambah anggota.',
      );
    }

    final memberRef = _members(organizationId).doc(cleanUid);

    final membershipRef = _membershipIndex(
      cleanUid,
      organizationId,
    );

    await _firestore.runTransaction<void>(
      (transaction) async {
        final existing = await transaction.get(
          memberRef,
        );

        if (existing.exists) {
          throw StateError(
            'Pengguna sudah menjadi anggota.',
          );
        }

        transaction.set(memberRef, {
          'uid': cleanUid,
          'fullName': cleanName,
          'role': role.name,
          'divisionId': cleanDivision == null || cleanDivision.isEmpty
              ? null
              : cleanDivision,
          'joinedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(membershipRef, {
          'organizationId': organizationId,
          'joinedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }
}
