import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_model.dart';

class UserRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  UserRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection('profiles');

  Stream<UserModel?> watchUser(String uid) {
    return _profiles.doc(uid).snapshots().map(
      (document) {
        if (!document.exists) return null;

        return UserModel.fromFirestore(document);
      },
    );
  }

  Future<UserModel?> getUser(String uid) async {
    final document = await _profiles.doc(uid).get();

    if (!document.exists) return null;

    return UserModel.fromFirestore(document);
  }

  Future<void> createProfile({
    required String fullName,
    required String nim,
    required String institution,
  }) async {
    final authUser = _auth.currentUser;

    if (authUser == null || authUser.isAnonymous || authUser.email == null) {
      throw StateError(
        'Pengguna belum login menggunakan email.',
      );
    }

    final name = fullName.trim();

    if (name.length < 3 || name.length > 100) {
      throw ArgumentError(
        'Nama harus terdiri dari 3–100 karakter.',
      );
    }

    if (nim.trim().length > 30 || institution.trim().length > 150) {
      throw ArgumentError('Data profil terlalu panjang.');
    }

    final profile = UserModel(
      uid: authUser.uid,
      fullName: name,
      email: authUser.email!,
      nim: nim.trim(),
      institution: institution.trim(),
    );

    final reference = _profiles.doc(authUser.uid);

    await _firestore.runTransaction(
      (transaction) async {
        final existing = await transaction.get(reference);

        if (!existing.exists) {
          transaction.set(
            reference,
            profile.toCreateMap(),
          );
        }
      },
    );
  }

  Future<void> updateProfile({
    required String fullName,
    required String nim,
    required String institution,
  }) async {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Pengguna belum login.');
    }

    final name = fullName.trim();

    if (name.length < 3 ||
        name.length > 100 ||
        nim.trim().length > 30 ||
        institution.trim().length > 150) {
      throw ArgumentError('Data profil tidak valid.');
    }

    await _profiles.doc(user.uid).update({
      'fullName': name,
      'nim': nim.trim(),
      'institution': institution.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
