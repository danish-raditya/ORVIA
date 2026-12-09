import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:org_activity_manager/data/activity_repository.dart';
import 'package:org_activity_manager/data/local_storage_service.dart';
import 'package:org_activity_manager/data/task_repository.dart';
import 'package:org_activity_manager/models/user.dart';
import 'package:org_activity_manager/screens/login_screen.dart';
import 'package:org_activity_manager/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('User Role & Permissions Tests', () {
    test('Admin role should have full access permissions', () {
      const role = UserRole.admin;
      expect(role.canManageActivities, isTrue);
      expect(role.canCreateTask, isTrue);
      expect(role.canEditTask, isTrue);
      expect(role.canDeleteTask, isTrue);
      expect(role.canUpdateTaskStatus, isTrue);
      expect(role.canResetData, isTrue);
      expect(role.internationalLabel, contains('Project Director'));
    });

    test(
        'Coordinator role should manage tasks but not activities or database reset',
        () {
      const role = UserRole.coordinator;
      expect(role.canManageActivities, isFalse);
      expect(role.canCreateTask, isTrue);
      expect(role.canEditTask, isTrue);
      expect(role.canDeleteTask, isTrue);
      expect(role.canUpdateTaskStatus, isTrue);
      expect(role.canResetData, isFalse);
      expect(role.internationalLabel, contains('Division Lead'));
    });

    test('Member role should only update task progress and read activities',
        () {
      const role = UserRole.member;
      expect(role.canManageActivities, isFalse);
      expect(role.canCreateTask, isFalse);
      expect(role.canEditTask, isFalse);
      expect(role.canDeleteTask, isFalse);
      expect(role.canUpdateTaskStatus, isTrue);
      expect(role.canResetData, isFalse);
      expect(role.internationalLabel, contains('Field Contributor'));
    });
  });

  group('AuthService Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Should authenticate admin with correct credentials', () async {
      final prefs = await SharedPreferences.getInstance();
      final authService = AuthService(prefs);

      final user = await authService.login(
        username: 'admin',
        password: 'admin123',
      );

      expect(user, isNotNull);
      expect(user!.role, equals(UserRole.admin));
      expect(user.name, contains('Ahmad Danish'));
      expect(authService.isLoggedIn, isTrue);
    });

    test('Should authenticate with NIM or email', () async {
      final prefs = await SharedPreferences.getInstance();
      final authService = AuthService(prefs);

      // Login using NIM for coordinator
      final userByNim = await authService.login(
        username: '240605110256',
        password: 'koor123',
      );
      expect(userByNim, isNotNull);
      expect(userByNim!.role, equals(UserRole.coordinator));

      // Login using email for member
      final userByEmail = await authService.login(
        username: 'faizul@hmif.uin-malang.ac.id',
        password: 'anggota123',
      );
      expect(userByEmail, isNotNull);
      expect(userByEmail!.role, equals(UserRole.member));
    });

    test('Should reject invalid credentials', () async {
      final prefs = await SharedPreferences.getInstance();
      final authService = AuthService(prefs);

      final user = await authService.login(
        username: 'admin',
        password: 'wrongpassword',
      );

      expect(user, isNull);
      expect(authService.isLoggedIn, isFalse);
    });

    test('Logout should clear session', () async {
      final prefs = await SharedPreferences.getInstance();
      final authService = AuthService(prefs);

      await authService.login(
        username: 'admin',
        password: 'admin123',
      );
      expect(authService.isLoggedIn, isTrue);

      await authService.logout();
      expect(authService.isLoggedIn, isFalse);
      expect(authService.currentUser, isNull);
    });
  });

  group('LoginScreen Widget Tests', () {
    testWidgets('LoginScreen renders header, form inputs, and demo accounts',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final auth = AuthService(prefs);
      final actRepo = ActivityRepository(storage);
      final taskRepo = TaskRepository(storage);

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            authService: auth,
            storageService: storage,
            activityRepository: actRepo,
            taskRepository: taskRepo,
          ),
        ),
      );

      expect(find.text('Welcome to ORVIA'), findsOneWidget);
      expect(find.text('Manajemen Kegiatan'), findsOneWidget);
      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Akses Cepat Demo Role (International Demo)'),
          findsOneWidget);
      expect(find.text('Ahmad Danish Raditya'), findsOneWidget);
      expect(find.text('Ahmad Naqib Asy-Syibly'), findsOneWidget);
      expect(find.text('Faizul Huda'), findsOneWidget);
    });
  });
}
