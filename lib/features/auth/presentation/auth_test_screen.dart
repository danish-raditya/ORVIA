import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../profile/presentation/profile_gate.dart';
import '../data/auth_repository.dart';

// ============================================================
// ORVIA - AUTHENTICATION GATE
// ============================================================

class AuthTestScreen extends StatefulWidget {
  const AuthTestScreen({super.key});

  @override
  State<AuthTestScreen> createState() => _AuthTestScreenState();
}

class _AuthTestScreenState extends State<AuthTestScreen> {
  final AuthRepository _repository = AuthRepository();

  late Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = _repository.authStateChanges;
  }

  void _retry() {
    setState(() {
      _authStream = _repository.authStateChanges;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 72,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Gagal memuat sesi pengguna.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Periksa koneksi internet '
                        'dan coba kembali.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _retry,
                        icon: const Icon(
                          Icons.refresh_rounded,
                        ),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoadingScreen();
        }

        final user = snapshot.data;

        if (user != null) {
          return ProfileGate(
            key: ValueKey(user.uid),
            user: user,
          );
        }

        return const _AuthForm();
      },
    );
  }
}

// ============================================================
// ORVIA - LOADING SCREEN
// ============================================================

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF4C1D95),
                      Color(0xFF8B5CF6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(
                  Icons.layers_rounded,
                  color: Colors.white,
                  size: 46,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'orvia.',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'One team. One workspace.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Menyiapkan ORVIA...',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ORVIA - AUTHENTICATION FORM
// ============================================================

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  // ----------------------------------------------------------
  // DEPENDENCIES
  // ----------------------------------------------------------

  final AuthRepository _repository = AuthRepository();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // ----------------------------------------------------------
  // CONTROLLERS
  // ----------------------------------------------------------

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // ----------------------------------------------------------
  // STATE
  // ----------------------------------------------------------

  bool _isLoading = false;
  bool _isRegister = false;
  bool _isPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;

  String? _activeDemoRole;

  // ----------------------------------------------------------
  // DEMO CONFIGURATION
  // ----------------------------------------------------------

  static const bool _enableDemoLogin = bool.fromEnvironment(
    'ENABLE_DEMO_LOGIN',
    defaultValue: false,
  );

  static const String _adminEmail = String.fromEnvironment(
    'DEMO_ADMIN_EMAIL',
  );

  static const String _adminPassword = String.fromEnvironment(
    'DEMO_ADMIN_PASSWORD',
  );

  static const String _coordinatorEmail = String.fromEnvironment(
    'DEMO_COORDINATOR_EMAIL',
  );

  static const String _coordinatorPassword = String.fromEnvironment(
    'DEMO_COORDINATOR_PASSWORD',
  );

  static const String _memberEmail = String.fromEnvironment(
    'DEMO_MEMBER_EMAIL',
  );

  static const String _memberPassword = String.fromEnvironment(
    'DEMO_MEMBER_PASSWORD',
  );

  bool get _showDemoAccess => kDebugMode && _enableDemoLogin && !_isRegister;

  // ==========================================================
  // VALIDATION
  // ==========================================================

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email);
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email wajib diisi.';
    }

    if (!_isValidEmail(email)) {
      return 'Format email tidak valid.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi.';
    }

    if (_isRegister && value.length < 8) {
      return 'Password minimal 8 karakter.';
    }

    return null;
  }

  String? _validateConfirmPassword(
    String? value,
  ) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi password wajib diisi.';
    }

    if (value != _passwordController.text) {
      return 'Konfirmasi password tidak sama.';
    }

    return null;
  }

  // ==========================================================
  // ERROR HANDLING
  // ==========================================================

  String _getErrorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';

      case 'email-already-in-use':
        return 'Email sudah terdaftar.';

      case 'weak-password':
        return 'Password terlalu lemah.';

      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Email atau password salah.';

      case 'user-disabled':
        return 'Akun telah dinonaktifkan.';

      case 'network-request-failed':
        return 'Periksa koneksi internet kamu.';

      case 'too-many-requests':
        return 'Terlalu banyak percobaan. '
            'Silakan coba lagi nanti.';

      case 'operation-not-allowed':
        return 'Metode login belum diaktifkan.';

      default:
        return 'Terjadi kesalahan ($code).';
    }
  }

  void _showMessage(
    String message, {
    bool isError = true,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              isError ? const Color(0xFFB91C1C) : const Color(0xFF047857),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // ==========================================================
  // LOGIN AND REGISTER
  // ==========================================================

  Future<void> _submit() async {
    if (_isLoading) return;

    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _isLoading = true;
      _activeDemoRole = null;
    });

    try {
      if (_isRegister) {
        await _repository.register(
          email: email,
          password: password,
        );
      } else {
        await _repository.signIn(
          email: email,
          password: password,
        );
      }

      // AuthTestScreen akan otomatis membuka
      // ProfileGate setelah authentication berhasil.
    } on FirebaseAuthException catch (e) {
      _showMessage(
        _getErrorMessage(e.code),
      );
    } catch (_) {
      _showMessage(
        'Terjadi kesalahan. Silakan coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _activeDemoRole = null;
        });
      }
    }
  }

  // ==========================================================
  // QUICK DEMO LOGIN
  // ==========================================================

  Future<void> _quickDemoLogin({
    required String role,
    required String email,
    required String password,
  }) async {
    if (!kDebugMode || !_enableDemoLogin) {
      return;
    }

    if (_isLoading) return;

    if (email.isEmpty || password.isEmpty) {
      _showMessage(
        'Konfigurasi akun demo belum tersedia.',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _activeDemoRole = role;
    });

    try {
      await _repository.signIn(
        email: email,
        password: password,
      );

      // Role tidak diberikan oleh tombol login.
      // Role asli dibaca dari membership Firestore.
    } on FirebaseAuthException catch (e) {
      _showMessage(
        _getErrorMessage(e.code),
      );
    } catch (_) {
      _showMessage(
        'Demo login gagal. Silakan coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _activeDemoRole = null;
        });
      }
    }
  }

  // ==========================================================
  // FORGOT PASSWORD
  // ==========================================================

  Future<void> _resetPassword() async {
    if (_isLoading) return;

    final email = _emailController.text.trim();

    if (!_isValidEmail(email)) {
      _showMessage(
        'Masukkan alamat email yang valid '
        'terlebih dahulu.',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    const resetMessage = 'Jika akun tersedia, instruksi reset '
        'password akan dikirim ke email tersebut.';

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      _showMessage(
        resetMessage,
        isError: false,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _showMessage(
          resetMessage,
          isError: false,
        );
      } else {
        _showMessage(
          _getErrorMessage(e.code),
        );
      }
    } catch (_) {
      _showMessage(
        'Gagal memproses reset password.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ==========================================================
  // TOGGLE LOGIN / REGISTER
  // ==========================================================

  void _toggleMode() {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    _formKey.currentState?.reset();

    setState(() {
      _isRegister = !_isRegister;

      _passwordController.clear();
      _confirmPasswordController.clear();

      _isPasswordHidden = true;
      _isConfirmPasswordHidden = true;
    });
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  // ==========================================================
  // MAIN BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  children: [
                    _buildHero(),
                    Center(
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(
                          maxWidth: 480,
                        ),
                        padding: const EdgeInsets.fromLTRB(
                          24,
                          28,
                          24,
                          32,
                        ),
                        child: _buildForm(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ==========================================================
  // PREMIUM HERO SECTION
  // ==========================================================

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(34),
        ),
        gradient: LinearGradient(
          colors: [
            Color(0xFF160D2D),
            Color(0xFF3B176F),
            Color(0xFF6D28D9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -55,
            top: -60,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(15),
              ),
            ),
          ),
          Positioned(
            right: -35,
            bottom: -100,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withAlpha(25),
                  width: 40,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              28,
              30,
              28,
              34,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(35),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withAlpha(40),
                        ),
                      ),
                      child: const Icon(
                        Icons.layers_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'orvia.',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'YOUR PRODUCTIVITY SPACE',
                    style: TextStyle(
                      color: Color(0xFFEDE9FE),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(
                    milliseconds: 250,
                  ),
                  child: Text(
                    _isRegister
                        ? 'Make teamwork\neffortless.'
                        : 'Great work\nstarts together.',
                    key: ValueKey(_isRegister),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'One team. One workspace.',
                  style: TextStyle(
                    color: Color(0xFFDDD6FE),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // LOGIN AND REGISTER FORM UI
  // ==========================================================

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isRegister ? 'Create account.' : 'Welcome back.',
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.8,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              _isRegister
                  ? 'Mulai perjalananmu bersama ORVIA.'
                  : 'Masuk dan kelola workspace kamu.',
              style: textTheme.bodyMedium,
            ),

            const SizedBox(height: 30),

            // EMAIL

            _buildLabel('Email address'),

            const SizedBox(height: 8),

            TextFormField(
              controller: _emailController,
              enabled: !_isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.email,
              ],
              autocorrect: false,
              validator: _validateEmail,
              decoration: _inputDecoration(
                hint: 'nama@email.com',
                icon: Icons.mail_outline_rounded,
              ),
            ),

            const SizedBox(height: 22),

            // PASSWORD

            _buildLabel('Password'),

            const SizedBox(height: 8),

            TextFormField(
              controller: _passwordController,
              enabled: !_isLoading,
              obscureText: _isPasswordHidden,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction:
                  _isRegister ? TextInputAction.next : TextInputAction.done,
              autofillHints: [
                _isRegister
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              validator: _validatePassword,
              decoration: _inputDecoration(
                hint: 'Masukkan password',
                icon: Icons.lock_outline_rounded,
              ).copyWith(
                suffixIcon: IconButton(
                  tooltip: _isPasswordHidden
                      ? 'Tampilkan password'
                      : 'Sembunyikan password',
                  onPressed: _isLoading
                      ? null
                      : () {
                          setState(() {
                            _isPasswordHidden = !_isPasswordHidden;
                          });
                        },
                  icon: Icon(
                    _isPasswordHidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              onFieldSubmitted: (_) {
                if (!_isRegister) {
                  _submit();
                }
              },
            ),

            // CONFIRM PASSWORD

            if (_isRegister) ...[
              const SizedBox(height: 22),
              _buildLabel('Confirm password'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _confirmPasswordController,
                enabled: !_isLoading,
                obscureText: _isConfirmPasswordHidden,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                autofillHints: const [
                  AutofillHints.newPassword,
                ],
                validator: _validateConfirmPassword,
                decoration: _inputDecoration(
                  hint: 'Ulangi password',
                  icon: Icons.lock_outline_rounded,
                ).copyWith(
                  suffixIcon: IconButton(
                    tooltip: _isConfirmPasswordHidden
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    onPressed: _isLoading
                        ? null
                        : () {
                            setState(() {
                              _isConfirmPasswordHidden =
                                  !_isConfirmPasswordHidden;
                            });
                          },
                    icon: Icon(
                      _isConfirmPasswordHidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                onFieldSubmitted: (_) {
                  _submit();
                },
              ),
            ],

            // FORGOT PASSWORD

            if (!_isRegister)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isLoading ? null : _resetPassword,
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // SUBMIT BUTTON

            _buildSubmitButton(),

            const SizedBox(height: 20),

            // CHANGE AUTH MODE

            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _isRegister ? 'Sudah punya akun?' : 'New to ORVIA?',
                  style: textTheme.bodyMedium,
                ),
                TextButton(
                  onPressed: _isLoading ? null : _toggleMode,
                  child: Text(
                    _isRegister ? 'Sign In' : 'Sign Up',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            // QUICK DEMO ACCESS

            if (_showDemoAccess) ...[
              const SizedBox(height: 24),
              _buildDemoAccess(),
            ],

            const SizedBox(height: 28),

            const Divider(
              color: AppColors.border,
            ),

            const SizedBox(height: 18),

            // SECURITY FOOTER

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Protected by Firebase Authentication',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              'ORVIA — Make teamwork effortless.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // MAIN SUBMIT BUTTON
  // ==========================================================

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: FilledButton(
        onPressed: _isLoading ? null : _submit,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFA78BFA),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isLoading && _activeDemoRole == null
            ? const SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      _isRegister ? 'Create Account' : 'Sign In',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                  ),
                ],
              ),
      ),
    );
  }

  // ==========================================================
  // QUICK DEMO ACCESS UI
  // ==========================================================

  Widget _buildDemoAccess() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFDDD6FE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Quick Demo Access',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Text(
            'Explore ORVIA with different roles.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 20),

          // ADMINISTRATOR

          _demoRoleCard(
            role: 'admin',
            title: 'Administrator',
            subtitle: 'Akun demo administrator',
            icon: Icons.admin_panel_settings_outlined,
            color: const Color(0xFF6D28D9),
            email: _adminEmail,
            password: _adminPassword,
          ),

          const SizedBox(height: 12),

          // COORDINATOR

          _demoRoleCard(
            role: 'coordinator',
            title: 'Coordinator',
            subtitle: 'Akun demo koordinator',
            icon: Icons.groups_2_outlined,
            color: const Color(0xFF2563EB),
            email: _coordinatorEmail,
            password: _coordinatorPassword,
          ),

          const SizedBox(height: 12),

          // MEMBER

          _demoRoleCard(
            role: 'member',
            title: 'Member',
            subtitle: 'Akun demo anggota',
            icon: Icons.person_outline_rounded,
            color: const Color(0xFF059669),
            email: _memberEmail,
            password: _memberPassword,
          ),

          const SizedBox(height: 18),

          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.code_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Development mode only',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DEMO ROLE CARD
  // ==========================================================

  Widget _demoRoleCard({
    required String role,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String email,
    required String password,
  }) {
    final bool configured = email.isNotEmpty && password.isNotEmpty;

    final bool isActive = _isLoading && _activeDemoRole == role;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isActive ? color : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _isLoading || !configured
            ? null
            : () {
                _quickDemoLogin(
                  role: role,
                  email: email,
                  password: password,
                );
              },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      !configured
                          ? 'Konfigurasi belum tersedia'
                          : isActive
                              ? 'Signing in...'
                              : subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isActive)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: color,
                  ),
                )
              else
                Icon(
                  configured ? Icons.arrow_forward_rounded : Icons.lock_outline,
                  color: color,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // FORM LABEL
  // ==========================================================

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // ==========================================================
  // INPUT DECORATION
  // ==========================================================

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFF94A3B8),
      ),
      prefixIcon: Icon(
        icon,
        color: AppColors.textSecondary,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.primary,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFDC2626),
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFDC2626),
          width: 1.5,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.border,
        ),
      ),
    );
  }
}
