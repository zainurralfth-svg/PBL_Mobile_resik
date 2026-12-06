import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:async';
import 'package:resik/theme/app_colors.dart';
import '../../../services/api_client.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  // ✅ TAMBAH FUNCTION INI:
  Future<void> _saveFcmTokenToBackend(String userId, String tipe) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('saved_fcm_token');

      FirebaseMessaging messaging = FirebaseMessaging.instance;
      String? currentToken = await messaging.getToken();

      print('🔵 FCM Token saat login: $currentToken');

      if (currentToken != null) {
        // ✅ PENTING: Hanya kirim ke backend jika token BERBEDA atau BELUM PERNAH disimpan
        if (currentToken != savedToken) {
          final response = await ApiClient.post(
            Uri.parse(ApiConfig.saveFcmToken),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': int.parse(userId),
              'tipe': tipe,
              'fcm_token': currentToken,
            }),
          );
          if (response.statusCode == 200) {
            final result = jsonDecode(response.body);
            if (result['status'] == 'success') {
              print('✅ FCM Token berhasil disimpan ke backend!');
              // ✅ Simpan token ke SharedPreferences agar tidak dikirim lagi saat login berikutnya
              await prefs.setString('saved_fcm_token', currentToken);
            }
          }
        } else {
          print('✅ Token tidak berubah, skip pengiriman ke backend.');
        }
        // Jika currentToken == savedToken, tidak melakukan apa-apa (Hemat request)
      }
    } catch (e) {
      print('❌ Error save FCM token: $e');
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Email dan password wajib diisi');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.login),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 30));

      setState(() => _isLoading = false);
      final result = jsonDecode(response.body);

      if (result['status'] == 'success') {
        final String tipe = result['data']['tipe'] ?? '';

        if (tipe.isEmpty) {
          _showSnackBar('Tipe user tidak ditemukan');
          return;
        }

        final Map<String, dynamic> userData = Map<String, dynamic>.from(
          result['data']['user'] ?? {},
        );

        userData['tipe'] = tipe;

        String? userId;
        if (tipe == 'masyarakat') {
          userId = userData['id_masyarakat']?.toString();
        } else if (tipe == 'pns') {
          userId = userData['id_pns']?.toString();
        } else if (tipe == 'petugas') {
          userId = userData['id_petugas']?.toString();
        }

        if (userId == null) {
          _showSnackBar('ID user tidak valid');
          return;
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', jsonEncode(userData));
        await prefs.setString('user_type', tipe);
        await prefs.setBool('is_logged_in', true);
        await ApiClient.saveToken(result['data']['token']?.toString());
        final now = DateTime.now();

        await prefs.setInt('login_timestamp', now.millisecondsSinceEpoch);
        await prefs.setString(
          'login_date',
          DateFormat('yyyy-MM-dd').format(now),
        );

        debugPrint("✅ Login sukses! Tipe: $tipe, User ID: $userId");

        // KIRIM FCM TOKEN KE BACKEND
        await _saveFcmTokenToBackend(userId, tipe);

        double initialSaldo = 0;
        double initialSetoran = 0;

        if (tipe == 'masyarakat' || tipe == 'pns') {
          try {
            final saldoResponse = await http
                .get(
                  Uri.parse(
                    '${ApiConfig.baseUrl}/get-saldo?user_id=$userId&tipe=$tipe',
                  ),
                  headers: {'Accept': 'application/json'},
                )
                .timeout(const Duration(seconds: 5));

            if (saldoResponse.statusCode == 200) {
              final saldoResult = jsonDecode(saldoResponse.body);
              if (saldoResult['status'] == 'success') {
                initialSaldo = (saldoResult['data']['saldo'] ?? 0).toDouble();
                initialSetoran = (saldoResult['data']['total_setoran'] ?? 0)
                    .toDouble();
              }
            }
          } on TimeoutException {
            if (mounted) setState(() => _isLoading = false);
            _showSnackBar(
              'Server terlalu lama merespons. Pastikan server Laravel aktif dan HP terhubung ke Wi-Fi yang sama.',
            );
          } catch (e) {
            debugPrint("⚠️ Gagal fetch saldo awal: $e");
          }
        }

        if (tipe == 'masyarakat' || tipe == 'pns') {
          Navigator.pushReplacementNamed(
            context,
            '/home-user',
            arguments: {
              'initialSaldo': initialSaldo,
              'initialTotalSetoran': initialSetoran,
            },
          );
        } else if (tipe == 'petugas') {
          Navigator.pushReplacementNamed(context, '/home-admin');
        } else {
          _showSnackBar('Tipe user tidak dikenali');
        }

        _showSnackBar('Login berhasil!');
      } else {
        _showSnackBar(result['message'] ?? 'Login gagal');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Login Error: $e");
      _showSnackBar('Terjadi kesalahan: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),
                Image.asset(
                  'assets/images/login-pict.png',
                  height: 180,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 180,
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person, size: 100, color: Colors.white),
                          SizedBox(height: 5),
                          Text(
                            'Ilustrasi Login',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Container(
                  margin: const EdgeInsets.only(top: 0),
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'LOGIN',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                          fontFamily: 'Montserrat',
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildLabel('Email'),
                      _buildTextField(
                        hint: 'Masukkan Emailmu',
                        prefixIcon: Icons.email_outlined,
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      _buildLabel('Kata Sandi'),
                      _buildTextField(
                        hint: 'Masukkan Kata Sandi',
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        controller: _passwordCtrl,
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/forgot-password');
                          },
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Lupa kata sandi?',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _isLoading ? null : _handleLogin,
                            borderRadius: BorderRadius.circular(12),
                            child: Center(
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Masuk',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Montserrat',
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: Colors.grey[300],
                              thickness: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              'atau',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 14,
                                fontFamily: 'Montserrat',
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: Colors.grey[300],
                              thickness: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Belum punya akun? ',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(context, '/register');
                            },
                            child: const Text(
                              'Daftar Disini',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Montserrat',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
            fontFamily: 'Montserrat',
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String hint,
    required IconData prefixIcon,
    bool obscureText = false,
    required TextEditingController controller,
    TextInputType? keyboardType,
  }) {
    final isPasswordField = obscureText;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPasswordField ? _obscurePassword : false,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontFamily: 'Montserrat',
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey[400],
            fontFamily: 'Montserrat',
          ),
          prefixIcon: Icon(prefixIcon, color: AppColors.primary),
          // ✅ ICON MATA untuk show/hide password
          suffixIcon: isPasswordField
              ? IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: AppColors.primary,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
