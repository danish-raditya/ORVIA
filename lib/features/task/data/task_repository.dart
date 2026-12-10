import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../member/data/member_role.dart';
import 'organization_task.dart';

class TaskAssignee {
  final String uid;
  final String role;
  final String label;
  final String? divisionId;

  const TaskAssignee({
    required this.uid,
    required this.role,
    required this.label,
    this.divisionId,
  });
}

class TaskRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TaskRepository({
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

  CollectionReference<Map<String, dynamic>> _tasks(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('tasks');
  }

  CollectionReference<Map<String, dynamic>> _members(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('members');
  }

  CollectionReference<Map<String, dynamic>> _records(
    String organizationId,
  ) {
    return _firestore
        .collection('organizations')
        .doc(organizationId)
        .collection('member_records');
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'coordinator':
        return 'Koordinator';
      default:
        return 'Anggota';
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchMyMembership(
      String organizationId) {
    return _members(organizationId).doc(currentUid).snapshots();
  }

  Stream<List<OrganizationTask>> watchTasks({
    required String organizationId,
    required MemberRole role,
    String? divisionId,
  }) async* {
    Query<Map<String, dynamic>> query = _tasks(organizationId);

    switch (role) {
      case MemberRole.admin:
        break;

      case MemberRole.coordinator:
        if (divisionId == null || divisionId.isEmpty) {
          yield <OrganizationTask>[];
          return;
        }

        query = query.where(
          'divisionId',
          isEqualTo: divisionId,
        );

        break;

      case MemberRole.member:
        final uid = currentUid;

        final linkSnapshot = await _firestore
            .collection('organizations')
            .doc(organizationId)
            .collection('account_links')
            .doc(uid)
            .get();

        final recordId = linkSnapshot.data()?['recordId'] as String?;

        if (recordId != null && recordId.isNotEmpty && recordId != uid) {
          query = query.where(
            'assigneeId',
            whereIn: [uid, recordId],
          );
        } else {
          query = query.where(
            'assigneeId',
            isEqualTo: uid,
          );
        }

        break;
    }

    yield* query.snapshots().map((snapshot) {
      final tasks = snapshot.docs.map(OrganizationTask.fromFirestore).toList();

      tasks.sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }

        final first = a.deadline;
        final second = b.deadline;

        if (first == null && second == null) {
          return a.title.compareTo(b.title);
        }

        if (first == null) return 1;
        if (second == null) return -1;

        return first.compareTo(second);
      });

      return tasks;
    });
  }

  Future<List<TaskAssignee>> getAssignees({
    required String organizationId,
    required MemberRole role,
    String? divisionId,
  }) async {
    if (role == MemberRole.member) {
      return <TaskAssignee>[];
    }

    Query<Map<String, dynamic>> accountQuery = _members(organizationId);

    Query<Map<String, dynamic>> recordQuery = _records(organizationId);

    if (role == MemberRole.coordinator) {
      if (divisionId == null || divisionId.isEmpty) {
        return <TaskAssignee>[];
      }

      accountQuery = accountQuery.where(
        'divisionId',
        isEqualTo: divisionId,
      );

      recordQuery = recordQuery.where(
        'divisionId',
        isEqualTo: divisionId,
      );
    }

    final snapshots = await Future.wait([
      accountQuery.get(),
      recordQuery.get(),
    ]);

    final accountSnapshot = snapshots[0];
    final recordSnapshot = snapshots[1];

    final results = <String, TaskAssignee>{};

    // ANGGOTA YANG MEMPUNYAI AKUN LOGIN

    for (final document in accountSnapshot.docs) {
      final data = document.data();

      final memberRole = data['role'] as String;

      final name = (data['fullName'] as String?)?.trim();

      final shortId =
          document.id.length > 8 ? document.id.substring(0, 8) : document.id;

      final roleLabel = _roleLabel(memberRole);

      final label = document.id == currentUid
          ? 'Saya ($roleLabel)'
          : '${name == null || name.isEmpty ? shortId : name}'
              ' — $roleLabel';

      results[document.id] = TaskAssignee(
        uid: document.id,
        role: memberRole,
        label: label,
        divisionId: data['divisionId'] as String?,
      );
    }

    // ANGGOTA YANG DIINPUT MANUAL OLEH ADMIN

    for (final document in recordSnapshot.docs) {
      final data = document.data();

      final linkedUid = data['linkedUid'] as String?;

      if (linkedUid != null && results.containsKey(linkedUid)) {
        continue;
      }

      final memberRole = data['role'] as String;

      final name = data['fullName'] as String;

      final nim = data['nim'] as String;

      results[document.id] = TaskAssignee(
        uid: document.id,
        role: memberRole,
        label: '$name — $nim',
        divisionId: data['divisionId'] as String?,
      );
    }

    final assignees = results.values.toList();

    assignees.sort(
      (a, b) => a.label.toLowerCase().compareTo(
            b.label.toLowerCase(),
          ),
    );

    return assignees;
  }

  void _validateTask({
    required String title,
    required String description,
    required String assigneeId,
  }) {
    if (title.trim().length < 3 || title.trim().length > 150) {
      throw ArgumentError(
        'Judul tugas harus 3–150 karakter.',
      );
    }

    if (description.trim().length > 2000) {
      throw ArgumentError(
        'Deskripsi maksimal 2000 karakter.',
      );
    }

    if (assigneeId.isEmpty) {
      throw ArgumentError(
        'Pilih penanggung jawab terlebih dahulu.',
      );
    }
  }

  Future<void> createTask({
    required String organizationId,
    required String title,
    required String description,
    required TaskAssignee assignee,
    required TaskPriority priority,
    DateTime? deadline,
  }) async {
    _validateTask(
      title: title,
      description: description,
      assigneeId: assignee.uid,
    );

    final reference = _tasks(organizationId).doc();

    final task = OrganizationTask(
      id: reference.id,
      title: title.trim(),
      description: description.trim(),
      assigneeId: assignee.uid,
      divisionId: assignee.divisionId,
      createdBy: currentUid,
      priority: priority,
      status: TaskStatus.todo,
      deadline: deadline,
    );

    await reference.set(task.toCreateMap());
  }

  Future<void> updateTask({
    required String organizationId,
    required String taskId,
    required String title,
    required String description,
    required TaskAssignee assignee,
    required TaskPriority priority,
    DateTime? deadline,
  }) async {
    _validateTask(
      title: title,
      description: description,
      assigneeId: assignee.uid,
    );

    await _tasks(organizationId).doc(taskId).update({
      'title': title.trim(),
      'description': description.trim(),
      'assigneeId': assignee.uid,
      'divisionId': assignee.divisionId,
      'priority': priority.name,
      'deadline': deadline == null ? null : Timestamp.fromDate(deadline),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStatus({
    required String organizationId,
    required String taskId,
    required TaskStatus status,
  }) async {
    await _tasks(organizationId).doc(taskId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
      'completedAt':
          status == TaskStatus.completed ? FieldValue.serverTimestamp() : null,
    });
  }

  Future<void> deleteTask({
    required String organizationId,
    required String taskId,
  }) async {
    await _tasks(organizationId).doc(taskId).delete();
  }
}
