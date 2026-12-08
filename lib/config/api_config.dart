class ApiConfig {
  // 🔧 KONTROL MODE: false = Local/Maintenance, true = Production
  static const bool isProduction = false;
  // 🌐 Base URL dinamis berdasarkan mode
  static String get _baseUrl {
    if (isProduction) {
      return 'https://resik.pbltifnganjuk.com';
    } else {
      // 📱 Android Emulator  → 'http://10.0.2.2:8000'
      // 🍎 iOS Simulator/Web → 'http://localhost:8000'
      // 📱 HP Fisikal (WiFi) → 'http://192.168.1.xx:8000' (ganti xx dengan IP Laptop)
      return 'https://resik.pbltifnganjuk.com'; // ganti dengan IPv4 laptop kamu
    }
  }

  static String get baseUrl => '$_baseUrl/api';
  static String get storageUrl => '$_baseUrl/uploads';

  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ==================== 🔐 AUTH ENDPOINTS ====================
  static String get register => '$baseUrl/register';
  static String get login => '$baseUrl/login';
  static String get logout => '$baseUrl/logout';
  static String get forgotPassword => '$baseUrl/forgot-password';
  static String get verifyOtp => '$baseUrl/verify-otp';
  static String get resetPassword => '$baseUrl/reset-password';

  // ==================== 👤 PROFILE & USER ====================
  static String get profile => '$baseUrl/profile';
  static String get profileUpdate => '$baseUrl/profile';

  /// FOTO
  static String get updateFoto => '$baseUrl/profile';

  /// EMAIL
  static String get sendEmailOtp => '$baseUrl/send-email-otp';
  static String get sendPasswordOtp => '$baseUrl/send-password-otp';
  static String get verifyEmailOtp => '$baseUrl/verify-email-otp';
  static String get updateEmail => '$baseUrl/update-email';

  /// PASSWORD
  static String get updatePassword => '$baseUrl/update-password';

  /// FCM
  static String get saveFcmToken => '$baseUrl/save-fcm-token';

  /// SALDO
  static String get getSaldo => '$baseUrl/get-saldo';
  static String get totalSetoran => '$baseUrl/user/total-setoran';

  // ==================== 📊 DATA PUBLIK ====================
  static String get dinas => '$baseUrl/dinas';
  static String get artikel => '$baseUrl/artikel';
  static String get jenisSampah => '$baseUrl/jenis-sampah';

  // ==================== 📝 LAPORAN (SAMPAH ILEGAL) ====================
  static String get laporanStore => '$baseUrl/laporan';
  static String get laporanIndex => '$baseUrl/laporan';

  // ==================== 💰 PENARIKAN (BANK SAMPAH) ====================
  static String get penarikanStore => '$baseUrl/penarikan';
  static String get penarikanIndex => '$baseUrl/penarikan';

  // ==================== 🔄 TRANSAKSI SETOR (PETUGAS) ====================
  static String get cariPengguna => '$baseUrl/cari-pengguna';
  static String get transaksiSetorStore => '$baseUrl/transaksi-setor';

  // ==================== 🗂️ JENIS SAMPAH ====================
  static String get jenisSampahList => '$baseUrl/jenis-sampah';

  // ==================== 📋 RIWAYAT ====================
  static String get riwayatSetorIndex => '$baseUrl/riwayat-setor';
  static String get penjemputanStore => '$baseUrl/penjemputan/store';
  static String riwayatPenjemputan(int adminId) =>
      '$baseUrl/riwayat-penjemputan/$adminId';
  static String riwayatSetorPetugas(int idPetugas) =>
      '$baseUrl/riwayat-setor-admin/$idPetugas';

  // ==================== ♻️ B3 PETUGAS (PENJEMPUTAN) ====================
  // id_petugas dikirim lewat query / body (lihat PetugasSession.getId()).
  static String get petugasB3Ringkasan => '$baseUrl/petugas/b3-ringkasan';
  static String get petugasB3Rute => '$baseUrl/petugas/b3-rute';
  static String get b3Jenis => '$baseUrl/b3/jenis';
  static String get petugasB3Tasks => '$baseUrl/petugas/b3-tasks';
  static String petugasB3TaskStatus(dynamic idTask) =>
      '$baseUrl/petugas/b3-tasks/$idTask/status'; // POST multipart (foto)
  static String get petugasB3Muatan => '$baseUrl/petugas/b3-muatan';
  static String get petugasB3RuteSelesai => '$baseUrl/petugas/b3-rute/selesai';
  static String get petugasB3Riwayat => '$baseUrl/petugas/b3-riwayat';
  static String petugasB3TaskTidakAda(dynamic idTask) =>
      '$baseUrl/petugas/b3-tasks/$idTask/tidak-ada';

  // ==================== 📍 INFO TPS ====================
  static String get infoTps => '$baseUrl/tps';

  // ✅ HELPER GAMBAR (Otomatis ikut base URL local/prod)
  static String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';

    final parsedUrl = Uri.tryParse(path);
    String uploadPath;
    if (parsedUrl != null && parsedUrl.hasScheme) {
      final uploadsIndex = parsedUrl.pathSegments.indexOf('uploads');
      if (uploadsIndex == -1 ||
          uploadsIndex == parsedUrl.pathSegments.length - 1) {
        return path;
      }
      uploadPath = parsedUrl.pathSegments.skip(uploadsIndex + 1).join('/');
    } else {
      uploadPath = path.replaceFirst(RegExp(r'^/?(?:storage|uploads)/'), '');
    }

    if (uploadPath.isEmpty) return '';
    final encodedPath = uploadPath
        .split('/')
        .map(Uri.encodeComponent)
        .join('/');
    return '$baseUrl/media/$encodedPath';
  }
}
