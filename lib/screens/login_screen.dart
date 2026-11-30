import 'package:flutter/material.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nimController = TextEditingController(text: 'A22.2025.03094');
  final _passwordController = TextEditingController(text: 'okta125');
  bool _obscurePassword = true;
  bool _isLoading = false;

  // ===== DATABASE AKUN MAHASISWA RESMI KAMPUS UDINUS =====
  // Hanya mahasiswa aktif yang terdaftar di sistem kampus yang bisa login
  static const Map<String, Map<String, String>> _registeredStudents = {
    'A22.2025.03094': {
      'nama': 'Oktavia Ramadhani',
      'password': 'okta125',
    },
    'E11.2025.03095': {
      'nama': 'Farhan Jijima',
      'password': 'farhan2025',
    },
    'A12.2025.05678': {
      'nama': 'Siti Nurhaliza',
      'password': 'siti123',
    },
    'A11.2025.09101': {
      'nama': 'Dimas Pratama',
      'password': 'dimas123',
    },
  };

  @override
  void dispose() {
    _nimController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      final inputNim = _nimController.text.trim();
      final inputPassword = _passwordController.text.trim();

      // 1. Cek apakah NIM terdaftar sebagai mahasiswa aktif
      if (!_registeredStudents.containsKey(inputNim)) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'NIM tidak terdaftar di sistem! Anda bukan mahasiswa aktif perpustakaan kampus.'),
            backgroundColor: Color(0xFFC62828),
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // 2. Cek apakah password mahasiswa benar
      final student = _registeredStudents[inputNim]!;
      if (student['password'] != inputPassword) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Password salah! Silakan periksa kembali kata sandi Anda.'),
            backgroundColor: Color(0xFFE65100),
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // 3. Login Berhasil: Ambil nama resmi mahasiswa dari sistem
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainScreen(
            nim: inputNim,
            nama: student['nama']!,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ===== HEADER ATAS =====
          Container(
            width: double.infinity,
            height: 250,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0A1628), Color(0xFF1565C0)],
              ),
            ),
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.menu_book_rounded,
                        color: Colors.white, size: 44),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'LibarySystem',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Portal Mahasiswa Perpustakaan Kampus',
                    style: TextStyle(color: Color(0xFF90CAF9), fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          // ===== CARD FORM LOGIN MAHASISWA =====
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.lock_person_rounded,
                              color: Color(0xFF1565C0), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Login Mahasiswa Aktif',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0A1628)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Silakan masuk menggunakan NIM dan Password akun Anda',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const Divider(height: 24),

                      // ===== INPUT NIM MAHASISWA =====
                      const Text(
                        'NIM Mahasiswa',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1565C0)),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nimController,
                        decoration: InputDecoration(
                          hintText: 'Masukkan NIM (contoh: A22.2025.03094)',
                          prefixIcon: const Icon(Icons.badge_outlined,
                              color: Color(0xFF1565C0)),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: Color(0xFF1565C0), width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                        ),
                        validator: (v) => v!.isEmpty ? 'NIM wajib diisi' : null,
                      ),
                      const SizedBox(height: 16),

                      // ===== INPUT PASSWORD =====
                      const Text(
                        'Kata Sandi (Password)',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1565C0)),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Masukkan kata sandi',
                          prefixIcon: const Icon(Icons.lock_outline,
                              color: Color(0xFF1565C0)),
                          suffixIcon: IconButton(
                            icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: Colors.grey),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: Color(0xFF1565C0), width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                        ),
                        validator: (v) =>
                            v!.isEmpty ? 'Password wajib diisi' : null,
                      ),
                      const SizedBox(height: 24),

                      // ===== TOMBOL MASUK =====
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1565C0),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 3,
                          ),
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.login_rounded),
                          label: Text(
                            _isLoading
                                ? 'Memverifikasi...'
                                : 'MASUK KE PERPUSTAKAAN',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                                fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ===== INFO BOX KETENTUAN MAHASISWA =====
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F2FD),
                          border: Border.all(color: const Color(0xFFBBDEFB)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Icon(Icons.verified_user_outlined,
                                color: Color(0xFF1565C0), size: 18),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Aplikasi ini hanya dapat diakses oleh mahasiswa aktif yang memiliki akun resmi di sistem perpustakaan kampus UDINUS.',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF1565C0),
                                    height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Center(
                        child: Text('© 2026 Perpustakaan UDINUS • v1.0.0',
                            style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
