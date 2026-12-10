import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/user_model.dart';
import '../data/user_repository.dart';

class UserIdentityScreen extends StatefulWidget {
  const UserIdentityScreen({super.key});

  @override
  State<UserIdentityScreen> createState() => _UserIdentityScreenState();
}

class _UserIdentityScreenState extends State<UserIdentityScreen> {
  final _repository = UserRepository();

  Stream<UserModel?>? _profileStream;

  static const _primary = Color(0xFF6D28D9);
  static const _background = Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      _profileStream = _repository.watchUser(user.uid);
    }
  }

  Future<void> _copy(
    String value,
    String message,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: value),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Identitas Saya'),
      ),
      body: StreamBuilder<UserModel?>(
        stream: _profileStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Gagal memuat identitas.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final user = snapshot.data;

          if (user == null) {
            return const Center(
              child: Text('Profil tidak tersedia.'),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 580,
              ),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF241044),
                          Color(0xFF6D28D9),
                          Color(0xFF8B5CF6),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Text(
                              'orvia.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Spacer(),
                            Icon(
                              Icons.badge_outlined,
                              color: Colors.white,
                              size: 32,
                            ),
                          ],
                        ),
                        const SizedBox(height: 25),
                        const Text(
                          'KARTU IDENTITAS DIGITAL',
                          style: TextStyle(
                            color: Color(0xFFDDD6FE),
                            fontSize: 11,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.white24,
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          user.fullName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          user.email,
                          style: const TextStyle(
                            color: Color(0xFFEDE9FE),
                          ),
                        ),
                        const Divider(
                          height: 40,
                          color: Colors.white24,
                        ),
                        const Text(
                          'ID PENGGUNA',
                          style: TextStyle(
                            color: Color(0xFFDDD6FE),
                            fontSize: 11,
                            letterSpacing: 1.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SelectableText(
                          user.uid,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                      ),
                      onPressed: () => _copy(
                        user.uid,
                        'ID pengguna berhasil disalin.',
                      ),
                      icon: const Icon(Icons.copy),
                      label: const Text(
                        'Salin ID Pengguna',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: () => _copy(
                        'Nama: ${user.fullName}\n'
                            'Email: ${user.email}\n'
                            'ID Pengguna: ${user.uid}',
                        'Identitas berhasil disalin.',
                      ),
                      icon: const Icon(
                        Icons.content_copy,
                      ),
                      label: const Text(
                        'Salin Identitas Lengkap',
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: _primary,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Berikan ID pengguna kepada '
                            'admin organisasi agar kamu '
                            'dapat ditambahkan sebagai '
                            'anggota.',
                            style: TextStyle(
                              color: Color(0xFF4C1D95),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
