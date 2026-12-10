import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../member/data/member_role.dart';
import 'organization_activity.dart';

class ActivityRepository {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get currentUid {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Silakan masuk terlebih dahulu.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _activities(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('activities');
  }

  Query<Map<String, dynamic>> _visibleQuery({
    required String organizationId,
    required MemberRole role,
    String? divisionId,
  }) {
    final collection = _activities(organizationId);

    if (role == MemberRole.admin) {
      return collection;
    }

    if (divisionId == null || divisionId.isEmpty) {
      return collection.where(
        'divisionId',
        isNull: true,
      );
    }

    return collection.where(
      Filter.or(
        Filter('divisionId', isNull: true),
        Filter('divisionId', isEqualTo: divisionId),
      ),
    );
  }

  Stream<List<OrganizationActivity>> watchActivities({
    required String organizationId,
    required MemberRole role,
    String? divisionId,
  }) {
    return _visibleQuery(
      organizationId: organizationId,
      role: role,
      divisionId: divisionId,
    ).snapshots().map((snapshot) {
      final activities =
          snapshot.docs.map(OrganizationActivity.fromFirestore).toList();

      activities.sort(
        (a, b) => a.startAt.compareTo(b.startAt),
      );

      return activities;
    });
  }

  void _validate({
    required String name,
    required String description,
    required String location,
    required DateTime startAt,
    required DateTime endAt,
  }) {
    if (name.trim().length < 3 || name.trim().length > 150) {
      throw ArgumentError(
        'Nama kegiatan harus 3–150 karakter.',
      );
    }

    if (description.trim().length > 2000) {
      throw ArgumentError(
        'Deskripsi maksimal 2000 karakter.',
      );
    }

    if (location.trim().length > 200) {
      throw ArgumentError(
        'Lokasi maksimal 200 karakter.',
      );
    }

    if (!endAt.isAfter(startAt)) {
      throw ArgumentError(
        'Waktu selesai harus setelah waktu mulai.',
      );
    }
  }

  Future<void> createActivity({
    required String organizationId,
    required String name,
    required String description,
    required String location,
    required DateTime startAt,
    required DateTime endAt,
    String? divisionId,
  }) async {
    _validate(
      name: name,
      description: description,
      location: location,
      startAt: startAt,
      endAt: endAt,
    );

    final ref = _activities(organizationId).doc();

    final activity = OrganizationActivity(
      id: ref.id,
      name: name.trim(),
      description: description.trim(),
      location: location.trim(),
      divisionId: divisionId,
      startAt: startAt,
      endAt: endAt,
      createdBy: currentUid,
    );

    await ref.set(activity.toCreateMap());
  }

  Future<void> updateActivity({
    required String organizationId,
    required String activityId,
    required String name,
    required String description,
    required String location,
    required DateTime startAt,
    required DateTime endAt,
    String? divisionId,
  }) async {
    _validate(
      name: name,
      description: description,
      location: location,
      startAt: startAt,
      endAt: endAt,
    );

    await _activities(organizationId).doc(activityId).update({
      'name': name.trim(),
      'description': description.trim(),
      'location': location.trim(),
      'divisionId': divisionId,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteActivity({
    required String organizationId,
    required String activityId,
  }) async {
    await _activities(organizationId).doc(activityId).delete();
  }
}
