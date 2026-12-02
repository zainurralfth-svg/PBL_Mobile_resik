import 'package:flutter/material.dart';

/// Palet "Hijau Segar" RESIK. Ubah warna HANYA di file ini.
class AppColors {
  AppColors._();

  // Hijau utama
  static const Color primary = Color(
    0xFF3B8132,
  ); // header, tombol aktif (teks putih)
  static const Color primaryDark = Color(0xFF25591F); // judul, total harga
  static const Color primaryLight = Color(0xFF7FC06E); // aksen, ikon lembut

  // Gradasi header/tombol besar
  static const Color gradientStart = Color(0xFF2F6E28);
  static const Color gradientEnd = Color(0xFF56A64A);
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  // Background
  static const Color pageBg = Color(0xFFF3F9EF);
  static const Color cardBg = Color(0xFFE4F1DC);
  static const Color inactive = Color(0xFFD6EACB); // tombol/tab tidak aktif

  // Teks
  static const Color textPrimary = Color(0xFF1F2D1C);
  static const Color textSecondary = Color(0xFF5C6F58);

  // Aksen "trust" (link petugas, ikon info)
  static const Color teal = Color(0xFF0E9AA7);
  static const Color tealLight = Color(0xFFE0F4F6);

  // Fungsional
  static const Color success = Color(0xFF3B8132);
  static const Color warning = Color(0xFFF5B301);
  static const Color warningBg = Color(0xFFFFF6D6);
  static const Color warningText = Color(0xFF7A5C00);
  static const Color danger = Color(0xFFE5484D);
  static const Color dangerBg = Color(0xFFFDECEC);
  static const Color b3 = Color(0xFFF2790F); // khusus fitur B3 (peringatan)
  static const Color b3Bg = Color(0xFFFFF1E3);

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: teal,
      surface: Colors.white,
      error: danger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Montserrat',
      scaffoldBackgroundColor: pageBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }
}
