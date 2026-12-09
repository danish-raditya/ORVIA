import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'cloud/firebase_cloud_service.dart';
import 'data/cloud_data_store.dart';
import 'data/data_sources.dart';
import 'data/local_storage_service.dart';
import 'firebase_options.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  late final LocalStorageService storageService;
  late final AuthService authService;
  late final CloudDataStore cloudStore;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    storageService = await LocalStorageService.init();
    authService = await AuthService.init();
    await ReminderService().init();

    // Firebase Anonymous Auth wajib sebelum membaca/menulis Firestore.
    final cloudService = FirebaseCloudService();
    await cloudService.signInAnonymously();

    cloudStore = CloudDataStore(cloudService);
    await cloudStore.seedFromLocalIfEmpty(storageService);
  } catch (error, stackTrace) {
    debugPrint('Startup error: $error');
    debugPrint('$stackTrace');
    runApp(StartupErrorApp(error: error.toString()));
    return;
  }

  runApp(
    OrgActivityApp(
      authService: authService,
      storageService: storageService,
      activityRepository: cloudStore,
      taskRepository: cloudStore,
      cloudStore: cloudStore,
    ),
  );
}

class OrgActivityApp extends StatelessWidget {
  final AuthService authService;
  final LocalStorageService storageService;
  final ActivitySource activityRepository;
  final TaskSource taskRepository;
  final CloudDataStore? cloudStore;

  const OrgActivityApp({
    super.key,
    required this.authService,
    required this.storageService,
    required this.activityRepository,
    required this.taskRepository,
    this.cloudStore,
  });

  @override
  Widget build(BuildContext context) {
    final currentUser = authService.currentUser;

    // Palet Warna Ungu Elegan & Internasional (Royal Purple / Violet / Indigo)
    const primaryPurple = Color(0xFF6D28D9); // Violet 700
    const lightPurpleSurface = Color(0xFFF5F3FF); // Violet 50

    return MaterialApp(
      title: 'Manajemen Kegiatan Organisasi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryPurple,
          primary: primaryPurple,
          surface: lightPurpleSurface,
          surfaceContainerHighest:
              const Color(0xFFEDE9FE), // Soft Lavender Tint
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFAF9FF),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: Colors.transparent,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            color: Color(0xFF1E1B4B),
            fontSize: 18.5,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: primaryPurple),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            side: BorderSide(color: Color(0xFFE9D5FF)), // Soft purple border
          ),
          color: Colors.white,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primaryPurple,
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFDDD6FE),
          elevation: 2,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: primaryPurple, width: 2),
          ),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          side: const BorderSide(color: Color(0xFFDDD6FE)),
        ),
      ),
      home: currentUser != null
          ? DashboardScreen(
              currentUser: currentUser,
              authService: authService,
              storageService: storageService,
              activityRepository: activityRepository,
              taskRepository: taskRepository,
              cloudStore: cloudStore,
            )
          : LoginScreen(
              authService: authService,
              storageService: storageService,
              activityRepository: activityRepository,
              taskRepository: taskRepository,
              cloudStore: cloudStore,
            ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  final String error;

  const StartupErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFFFAF9FF),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.error_outline, size: 56, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Aplikasi gagal dimulai',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E1B4B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Firebase hanya dikonfigurasi untuk Android. '
                    'Jalankan di emulator Pixel_6 atau HP Android, bukan Windows/Chrome.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE9D5FF)),
                    ),
                    child: Text(
                      error,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Color(0xFF7F1D1D),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
