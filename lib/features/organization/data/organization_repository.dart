
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../member/data/member_role.dart';
import 'organization_model.dart';

class OrganizationRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  OrganizationRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore =
      firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get _currentUid {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Pengguna belum login.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>>
  get _organizations =>
      _firestore.collection('organizations');

  CollectionReference<Map<String, dynamic>>
  _memberships(String uid) {
    return _firestore
        .collection('memberships')
        .doc(uid)
        .collection('organizations');
  }

  Future<String> createOrganization({
    required String name,
    required String description,
  }) async {
    final uid = _currentUid;

    final cleanName = name.trim();
    final cleanDescription = description.trim();

    if (cleanName.length < 3 ||
        cleanName.length > 100) {
      throw ArgumentError(
        'Nama organisasi harus 3–100 karakter.',
      );
    }

    if (cleanDescription.length > 500) {
      throw ArgumentError(
        'Deskripsi maksimal 500 karakter.',
      );
    }

    final organizationRef = _organizations.doc();

    final memberRef = organizationRef
        .collection('members')
        .doc(uid);

    final membershipRef = _memberships(uid)
        .doc(organizationRef.id);

    final organization = OrganizationModel(
      id: organizationRef.id,
      name: cleanName,
      description: cleanDescription,
      ownerId: uid,
    );

    final batch = _firestore.batch();

    batch.set(
      organizationRef,
      organization.toCreateMap(),
    );

    batch.set(memberRef, {
      'uid': uid,
      'role': MemberRole.admin.name,
      'divisionId': null,
      'joinedAt': FieldValue.serverTimestamp(),
    });

    batch.set(membershipRef, {
      'organizationId': organizationRef.id,
      'joinedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    return organizationRef.id;
  }

  Stream<List<String>> watchOrganizationIds() {
    final uid = _currentUid;

    return _memberships(uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map((document) => document.id)
          .toList(),
    );
  }

  Stream<OrganizationModel> watchOrganization(
      String organizationId,
      ) {
    return _organizations
        .doc(organizationId)
        .snapshots()
        .map(OrganizationModel.fromFirestore);
  }

  Stream<MemberRole> watchMyRole(
      String organizationId,
      ) {
    final uid = _currentUid;

    return _organizations
        .doc(organizationId)
        .collection('members')
        .doc(uid)
        .snapshots()
        .map((document) {
      final data = document.data();

      if (data == null) {
        throw StateError(
          'Keanggotaan tidak ditemukan.',
        );
      }

      return MemberRole.fromValue(
        data['role'] as String,
      );
    });
  }
}
