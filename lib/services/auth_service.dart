import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

class UserAccount {
  final User user;
  final String password;

  const UserAccount({
    required this.user,
    required this.password,
  });
}

class AuthService {
  static const String _currentUserKey = 'org_current_user_data';
  static const String _isLoggedInKey = 'org_is_logged_in';

  final SharedPreferences _prefs;
  User? _currentUser;

  AuthService(this._prefs) {
    _loadSession();
  }

  static Future<AuthService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return AuthService(prefs);
  }

  /// Daftar akun demo bawaan yang mewakili masing-masing role kepanitiaan.
  static final List<UserAccount> presetAccounts = [
    const UserAccount(
      user: User(
        id: 'usr-admin-01',
        username: 'admin',
        name: 'Ahmad Danish Raditya',
        email: 'danish@hmif.uin-malang.ac.id',
        role: UserRole.admin,
        division: 'Badan Pengurus Harian (Ketua)',
        nim: '240605110217',
      ),
      password: 'admin123',
    ),
    const UserAccount(
      user: User(
        id: 'usr-koor-02',
        username: 'koordinator',
        name: 'Ahmad Naqib Asy-Syibly',
        email: 'naqib@hmif.uin-malang.ac.id',
        role: UserRole.coordinator,
        division: 'Divisi Acara & Operasional',
        nim: '240605110256',
      ),
      password: 'koor123',
    ),
    const UserAccount(
      user: User(
        id: 'usr-member-03',
        username: 'anggota',
        name: 'Faizul Huda',
        email: 'faizul@hmif.uin-malang.ac.id',
        role: UserRole.member,
        division: 'Divisi Publikasi & Desain',
        nim: '220605110101',
      ),
      password: 'anggota123',
    ),
  ];

  User? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  void _loadSession() {
    final raw = _prefs.getString(_currentUserKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _currentUser = User.fromJson(decoded);
      } catch (_) {
        _currentUser = null;
      }
    }
  }

  /// Melakukan autentikasi dengan mencocokkan username dan password.
  Future<User?> login({
    required String username,
    required String password,
  }) async {
    final trimmedUser = username.trim().toLowerCase();
    final trimmedPass = password.trim();

    for (final account in presetAccounts) {
      final matchUsername =
          account.user.username.toLowerCase() == trimmedUser ||
              account.user.email.toLowerCase() == trimmedUser ||
              account.user.nim == trimmedUser;

      if (matchUsername && account.password == trimmedPass) {
        _currentUser = account.user;
        await _prefs.setString(
          _currentUserKey,
          jsonEncode(account.user.toJson()),
        );
        await _prefs.setBool(_isLoggedInKey, true);
        return _currentUser;
      }
    }

    return null;
  }

  /// Login cepat untuk pengujian/demo dengan user tertentu langsung.
  Future<void> quickLoginAs(User user) async {
    _currentUser = user;
    await _prefs.setString(
      _currentUserKey,
      jsonEncode(user.toJson()),
    );
    await _prefs.setBool(_isLoggedInKey, true);
  }

  /// Mengakhiri sesi pengguna (Logout).
  Future<void> logout() async {
    _currentUser = null;
    await _prefs.remove(_currentUserKey);
    await _prefs.setBool(_isLoggedInKey, false);
  }
}
