import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import '../logic/conflict_resolver.dart';
import '../models/activity.dart';
import '../models/sync_conflict.dart';
import '../models/task.dart';
import '../models/user.dart';

/// Lapisan Cloud Firestore untuk project `manajemen_kegiatan`.
///
/// Tetap di project utama. Struktur default per-user:
/// users/{uid}/kegiatan/{kegiatanId}
/// users/{uid}/task/{taskId}
/// users/{uid}/preferences/settings
///
/// Untuk pemeriksaan ketat LKM12, collection `users/{uid}/catatan` juga tersedia
/// lewat method `...CatatanKuliah...`. Project Flutter tidak direname.
class FirebaseCloudService {
  FirebaseCloudService({
    FirebaseFirestore? firestore,
    firebase_auth.FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? firebase_auth.FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final firebase_auth.FirebaseAuth _auth;

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------

  firebase_auth.FirebaseAuth get auth => _auth;

  firebase_auth.User? get currentFirebaseUser => _auth.currentUser;

  String get uid => _requireUid();

  Future<firebase_auth.User> signInAnonymously() async {
    final current = _auth.currentUser;
    final user = current ?? (await _auth.signInAnonymously()).user;
    if (user == null) {
      throw StateError(
          'Firebase Authentication anonim tidak mengembalikan user.');
    }
    // Pastikan token auth sudah tersebar ke klien Firestore sebelum
    // snapshots() dipasang, supaya listener tidak sempat ditolak dengan
    // UNAUTHENTICATED saat cold start.
    await user.getIdToken();
    return user;
  }

  String _requireUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError(
        'Belum login Firebase. Panggil signInAnonymously() sebelum memakai Firestore.',
      );
    }
    return user.uid;
  }

  // ---------------------------------------------------------------------------
  // References
  // ---------------------------------------------------------------------------

  DocumentReference<Map<String, dynamic>> userRoot(String uid) =>
      _firestore.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> userRootForCurrentUser() =>
      userRoot(_requireUid());

  CollectionReference<Map<String, dynamic>> kegiatanCollectionFor(String uid) =>
      userRoot(uid).collection('kegiatan');

  CollectionReference<Map<String, dynamic>> kegiatanCollection() =>
      kegiatanCollectionFor(_requireUid());

  CollectionReference<Map<String, dynamic>> taskCollectionFor(String uid) =>
      userRoot(uid).collection('task');

  CollectionReference<Map<String, dynamic>> taskCollection() =>
      taskCollectionFor(_requireUid());

  CollectionReference<Map<String, dynamic>> preferencesCollection() =>
      userRootForCurrentUser().collection('preferences');

  CollectionReference<Map<String, dynamic>> conflictCollectionFor(String uid) =>
      userRoot(uid).collection('conflicts');

  CollectionReference<Map<String, dynamic>> conflictCollection() =>
      conflictCollectionFor(_requireUid());

  // LKM12 strict: users/{uid}/catatan/{idCatatan}
  CollectionReference<Map<String, dynamic>> catatanKuliahCollectionFor(
          String uid) =>
      userRoot(uid).collection('catatan');

  CollectionReference<Map<String, dynamic>> catatanKuliahCollection() =>
      catatanKuliahCollectionFor(_requireUid());

  // ---------------------------------------------------------------------------
  // User profile
  // ---------------------------------------------------------------------------

  Future<void> ensureUserProfile(User user) async {
    final uid = _requireUid();
    await userRoot(uid).set(
      {
        'uid': uid,
        'id': user.id.isNotEmpty ? user.id : uid,
        'username': user.username,
        'name': user.name,
        'email': user.email,
        'role': user.role.name,
        'division': user.division,
        'nim': user.nim,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  // ---------------------------------------------------------------------------
  // Kegiatan / Activity
  // ---------------------------------------------------------------------------

  Stream<List<Activity>> watchKegiatan() {
    return kegiatanCollection()
        .orderBy('eventDate')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_activityFromSnapshot).toList());
  }

  Future<bool> hasAnyKegiatan() async {
    final snapshot = await kegiatanCollection().limit(1).get();
    return snapshot.docs.isNotEmpty;
  }

  Future<Activity?> getKegiatan(String id) async {
    final doc = await kegiatanCollection().doc(id).get();
    if (!doc.exists) return null;
    return _activityFromSnapshot(doc);
  }

  Future<Activity> saveKegiatan(Activity activity) async {
    final collection = kegiatanCollection();
    final id = activity.id.trim().isEmpty ? collection.doc().id : activity.id;
    final docRef = collection.doc(id);
    final existing = await docRef.get();

    final base = <String, dynamic>{
      'id': id,
      'name': activity.name.trim(),
      'description': activity.description.trim(),
      'eventDate': Timestamp.fromDate(activity.eventDate),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (existing.exists) {
      await docRef.update(base);
    } else {
      await docRef.set({
        ...base,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    final saved = await docRef.get();
    return _activityFromSnapshot(saved);
  }

  Future<void> deleteKegiatan(String id) async {
    await deleteTasksByActivity(id);
    await kegiatanCollection().doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // TaskItem
  // ---------------------------------------------------------------------------

  Stream<List<TaskItem>> watchTasks() {
    return taskCollection()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_taskFromSnapshot).toList());
  }

  Future<bool> hasAnyTask() async {
    final snapshot = await taskCollection().limit(1).get();
    return snapshot.docs.isNotEmpty;
  }

  Stream<List<TaskItem>> watchTasksByActivity(String activityId) {
    return taskCollection()
        .where('activityId', isEqualTo: activityId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_taskFromSnapshot).toList());
  }

  Future<TaskItem?> getTask(String id) async {
    final doc = await taskCollection().doc(id).get();
    if (!doc.exists) return null;
    return _taskFromSnapshot(doc);
  }

  /// Menyimpan task dengan kontrol konkurensi optimistis.
  ///
  /// [task.revision] adalah revisi dokumen yang terakhir dilihat pengguna.
  /// Bila revisi server berbeda, [resolveTaskConflict] dipakai untuk
  /// menggabungkan kedua versi dan sebuah catatan konflik ditulis ke
  /// `users/{uid}/conflicts`.
  Future<TaskItem> saveTask(
    TaskItem task, {
    List<TaskItem> allTasks = const [],
  }) async {
    final collection = taskCollection();
    final id = task.id.trim().isEmpty ? collection.doc().id : task.id;
    final docRef = collection.doc(id);
    final conflictRef = conflictCollection().doc();

    return _firestore.runTransaction<TaskItem>((transaction) async {
      final snapshot = await transaction.get(docRef);
      final now = FieldValue.serverTimestamp();

      if (!snapshot.exists) {
        transaction.set(docRef, {
          ..._taskPayload(task, id: id),
          'revision': 1,
          'completedAt': task.status == TaskStatus.completed ? now : null,
          'createdAt': now,
          'updatedAt': now,
        });
        return task.copyWith(id: id, revision: 1);
      }

      final data = snapshot.data() ?? <String, dynamic>{};
      final serverRevision = (data['revision'] as num?)?.toInt() ?? 1;
      final baseRevision = task.revision <= 0 ? 1 : task.revision;
      var target = task;

      if (serverRevision != baseRevision) {
        final remote = _taskFromSnapshot(snapshot);
        final resolution = resolveTaskConflict(
          local: task,
          remote: remote,
          allTasks: allTasks,
        );
        target = resolution.merged;

        transaction.set(conflictRef, {
          'taskId': id,
          'taskTitle': remote.title,
          'activityId': remote.activityId,
          'localRevision': baseRevision,
          'remoteRevision': serverRevision,
          'resolvedRevision': serverRevision + 1,
          'fields': resolution.conflictingFields,
          'resolution': resolution.summary.isEmpty
              ? 'Tidak ada perbedaan field yang perlu digabung.'
              : resolution.summary,
          'createdAt': now,
        });
      }

      final nextRevision = serverRevision + 1;
      final completedAt = target.status == TaskStatus.completed
          ? (data['completedAt'] ?? now)
          : null;

      transaction.update(docRef, {
        ..._taskPayload(target, id: id),
        'revision': nextRevision,
        'completedAt': completedAt,
        'updatedAt': now,
      });

      return target.copyWith(
        id: id,
        revision: nextRevision,
        updatedAt: target.updatedAt,
      );
    });
  }

  Map<String, dynamic> _taskPayload(TaskItem task, {required String id}) => {
        'id': id,
        'activityId': task.activityId,
        'title': task.title.trim(),
        'note': task.note.trim(),
        'assignee': task.assignee,
        'deadline':
            task.deadline == null ? null : Timestamp.fromDate(task.deadline!),
        'priority': task.priority.name,
        'status': task.status.name,
        'dependsOn': task.dependsOn,
      };

  Future<void> updateTaskStatus(
    String taskId,
    TaskStatus status, {
    List<TaskItem> allTasks = const [],
  }) async {
    final docRef = taskCollection().doc(taskId);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;
      final data = snapshot.data() ?? <String, dynamic>{};
      final revision = (data['revision'] as num?)?.toInt() ?? 1;
      final now = FieldValue.serverTimestamp();
      transaction.update(docRef, {
        'status': status.name,
        'completedAt': status == TaskStatus.completed
            ? (data['completedAt'] ?? now)
            : null,
        'revision': revision + 1,
        'updatedAt': now,
      });
    });
  }

  Stream<List<SyncConflict>> watchConflicts() {
    return conflictCollection()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return SyncConflict.fromMap(doc.id, {
                ...data,
                'createdAt': _dateTime(data['createdAt']),
              });
            }).toList());
  }

  Future<void> deleteTask(String taskId) async {
    await taskCollection().doc(taskId).delete();
  }

  Future<List<TaskItem>> deleteTasksByActivity(String activityId) async {
    final snapshot =
        await taskCollection().where('activityId', isEqualTo: activityId).get();
    final removed = snapshot.docs.map(_taskFromSnapshot).toList();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    return removed;
  }

  // ---------------------------------------------------------------------------
  // Preferences
  // ---------------------------------------------------------------------------

  Future<void> setReminderEnabled(bool value) async {
    await preferencesCollection().doc('settings').set(
      {
        'reminderEnabled': value,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Stream<bool> watchReminderEnabled() {
    return preferencesCollection()
        .doc('settings')
        .snapshots()
        .map((doc) => (doc.data()?['reminderEnabled'] as bool?) ?? true);
  }

  // ---------------------------------------------------------------------------
  // LKM12 strict `catatan` support (additional, not replacing `kegiatan`/`task`)
  // ---------------------------------------------------------------------------

  Stream<List<Map<String, dynamic>>> watchCatatanKuliah() {
    return catatanKuliahCollection()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
  }

  Future<String> createCatatanKuliah({
    required String judul,
    required String isi,
  }) async {
    final doc = catatanKuliahCollection().doc();
    await doc.set({
      'id': doc.id,
      'judul': judul.trim(),
      'isi': isi.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> updateCatatanKuliah({
    required String idCatatan,
    required String judul,
    required String isi,
  }) async {
    await catatanKuliahCollection().doc(idCatatan).update({
      'judul': judul.trim(),
      'isi': isi.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteCatatanKuliah(String idCatatan) async {
    await catatanKuliahCollection().doc(idCatatan).delete();
  }

  // ---------------------------------------------------------------------------
  // Serialization
  // ---------------------------------------------------------------------------

  static Activity _activityFromSnapshot(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final id = _string(data['id']).isNotEmpty ? _string(data['id']) : doc.id;
    return Activity(
      id: id,
      name: _string(data['name']),
      description: _string(data['description']),
      eventDate: _dateTime(data['eventDate']) ?? DateTime.now(),
      createdAt: _dateTime(data['createdAt']) ?? DateTime.now(),
      updatedAt: _dateTime(data['updatedAt']),
    );
  }

  static TaskItem _taskFromSnapshot(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final id = _string(data['id']).isNotEmpty ? _string(data['id']) : doc.id;
    return TaskItem(
      id: id,
      activityId: _string(data['activityId']),
      title: _string(data['title']),
      note: _string(data['note']),
      assignee: data['assignee'] as String?,
      deadline: _dateTime(data['deadline']),
      priority: _priority(data['priority']),
      status: _status(data['status']),
      dependsOn: _stringList(data['dependsOn']),
      revision: (data['revision'] as num?)?.toInt() ?? 1,
      completedAt: _dateTime(data['completedAt']),
      createdAt: _dateTime(data['createdAt']) ?? DateTime.now(),
      updatedAt: _dateTime(data['updatedAt']) ?? DateTime.now(),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    return const [];
  }

  static TaskPriority _priority(Object? value) {
    final name = _string(value);
    return TaskPriority.values.firstWhere(
      (e) => e.name == name,
      orElse: () => TaskPriority.medium,
    );
  }

  static TaskStatus _status(Object? value) {
    final name = _string(value);
    return TaskStatus.values.firstWhere(
      (e) => e.name == name,
      orElse: () => TaskStatus.notStarted,
    );
  }

  static String _string(Object? value) => value is String ? value : '';

  static DateTime? _dateTime(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }
}
