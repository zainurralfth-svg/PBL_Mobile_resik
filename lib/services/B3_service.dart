import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/b3_model.dart';

/// Semua panggilan API B3 untuk warga.
///
/// Dua bagian punya saklar sendiri supaya bisa dipakai bertahap:
/// - [useDummyPeriode]     : periode dari web (sudah ada API-nya)
/// - [useDummyPendaftaran] : pendaftaran/riwayat warga (API-nya belum dibuat)
class B3Service {
  /// false = ambil periode asli yang dibuat admin di web.
  /// true  = data contoh (tanpa server).
  static const bool useDummyPeriode = false;

  /// true = data contoh sampai API pendaftaran B3 selesai.
  static const bool useDummyPendaftaran = false;

  /// Hanya berlaku saat [useDummyPeriode] = true:
  /// true -> contoh "periode dibuka" (W2), false -> "belum ada periode" (W3).
  static const bool dummyAdaPeriode = true;

  static Map<String, String> userQueryParameters(
    Map<String, dynamic> storedUser,
  ) {
    final storedData = storedUser['data'];
    final data = storedData is Map
        ? Map<String, dynamic>.from(storedData)
        : <String, dynamic>{};
    final nestedUser = storedUser['user'] ?? data['user'];
    final hasStoredUserFields =
        storedUser.containsKey('id_masyarakat') ||
        storedUser.containsKey('id_pns');
    final user = nestedUser is Map
        ? Map<String, dynamic>.from(nestedUser)
        : hasStoredUserFields
        ? storedUser
        : data.containsKey('id_masyarakat') || data.containsKey('id_pns')
        ? data
        : storedUser;

    final tipe =
        (user['tipe'] ??
                storedUser['tipe'] ??
                storedUser['user_type'] ??
                data['tipe'] ??
                '')
            .toString()
            .toLowerCase();
    final isPns =
        tipe == 'pns' ||
        (tipe.isEmpty &&
            (user['id_pns'] ?? storedUser['id_pns'] ?? data['id_pns']) != null);
    final normalizedType = isPns ? 'pns' : 'masyarakat';
    final rawId = isPns
        ? (user['id_pns'] ?? user['id'] ?? data['id_pns'] ?? data['id'])
        : (user['id_masyarakat'] ??
              user['id'] ??
              data['id_masyarakat'] ??
              data['id']);
    final userId = int.tryParse((rawId ?? '').toString());

    if (userId == null || userId <= 0) {
      throw Exception(
        'ID akun tidak ditemukan. Silakan logout, login kembali, lalu coba lagi.',
      );
    }

    return {
      'user_id': userId.toString(),
      'tipe': normalizedType,
      if (isPns)
        'id_pns': userId.toString()
      else
        'id_masyarakat': userId.toString(),
    };
  }

  /// Periode B3 untuk desa warga. null = belum ada periode.
  static Future<B3Periode?> getPeriodeAktif({String? idDesa}) async {
    if (useDummyPeriode) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!dummyAdaPeriode) return null;
      return B3Periode(
        id: 1,
        kecamatan: 'Bagor',
        desa: const ['Bagor', 'Balongrejo', 'Kedungsumber', 'Banaran'],
        tglBuka: DateTime(2026, 10, 12),
        tglTutup: DateTime(2026, 10, 25),
        tglJemput: DateTime(2026, 10, 29),
        beratMin: 2,
        beratMax: 20,
        status: 'Dibuka',
      );
    }
// get periode aktif dari backend 
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/b3/periode-aktif', 
    ).replace(queryParameters: {'id_desa': idDesa ?? ''});
    final body = await _get(uri);
    final data = body['data'];
    if (data == null) return null;
    return B3Periode.fromJson(Map<String, dynamic>.from(data as Map)); //mengembalikan data periode dari backend jadi b3 periode object 
  }

  /// Ringkasan pendaftaran B3 milik warga.
  static Future<List<B3Pendaftaran>> getPendaftaranSaya({
    required String userId,
    required String tipe,
  }) async {
    final parsedUserId = int.tryParse(userId);
    if (parsedUserId == null ||
        parsedUserId <= 0 ||
        !{'masyarakat', 'pns'}.contains(tipe)) {
      throw Exception(
        'Data akun tidak lengkap. Silakan logout lalu login kembali.',
      );
    }

    if (useDummyPendaftaran) {
      await Future.delayed(const Duration(milliseconds: 500));
      // Riwayat contoh, tidak bergantung pada ada/tidaknya periode.
      return [
        B3Pendaftaran(
          id: 2,
          jenisTeks: 'Baterai',
          status: 'Diverifikasi',
          beratVerifikasiKg: 3.5,
          tglVerifikasi: DateTime(2026, 9, 28),
        ),
      ];
    }
   // get pendaftaran saya dari backend 
    final uri = Uri.parse('${ApiConfig.baseUrl}/b3/riwayat').replace( 
      queryParameters: {
        'user_id': userId,
        'tipe': tipe,
        if (tipe == 'pns') 'id_pns': userId else 'id_masyarakat': userId,
      },
    );
    final body = await _get(uri);
    final list = (body['data'] as List? ?? const []);
    return list
        .map((e) => B3Pendaftaran.fromJson(Map<String, dynamic>.from(e as Map))) // mengubah json dari backend ke object be pendaftaran
        .toList();
  }

  /// Kirim pendaftaran B3 baru ke backend. Mengembalikan isi `data` dari respons
  /// (biasanya berisi id pendaftaran / nomor pendaftaran).
  ///
  /// TODO: samakan nama field di bawah dengan B3WargaController@store / Postman yang
  /// sudah berhasil menyimpan ke database.
  static Future<Map<String, dynamic>> daftar({ // kirim pendafatran ke backend 
    required int idPeriode,
    required List<String> jenis,
    double beratKg = 0,
    double literL = 0,
    required String desa,
    required String alamat,
    String keterangan = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final user =
        jsonDecode(prefs.getString('user_data') ?? '{}')
            as Map<String, dynamic>;
    final tipe = (user['tipe'] ?? '').toString();
    final isPns =
        tipe == 'pns' ||
        (user['id_masyarakat'] == null && user['id_pns'] != null);
    final rawId = isPns ? user['id_pns'] : user['id_masyarakat'];
    final userId = int.tryParse((rawId ?? '').toString());
    if (userId == null) {
      throw Exception('Data akun tidak lengkap. Silakan login ulang.');
    }

    // Nama field harus sama dengan validasi B3WargaController@store.
    // id_desa tidak dikirim: server mengambilnya dari data pengguna.
    // alamat/keterangan belum punya kolom di server, jadi tidak dikirim.
    final body = await _post(Uri.parse('${ApiConfig.baseUrl}/b3'), {
      'id_periode': idPeriode,
      if (isPns) 'id_pns': userId else 'id_masyarakat': userId,
      if (beratKg > 0) 'est_berat': beratKg,
      if (literL > 0) 'est_liter': literL,
      'items': jenis.map((j) => {'jenis_b3': j}).toList(),
    });
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  /// Jenis B3 yang aktif, dari tabel Jenis & Harga (kategori B3) di web ,MUNCUL DI MOBILE 
  static Future<List<Map<String, dynamic>>> getJenis() async {
    final body = await _get(Uri.parse(ApiConfig.b3Jenis));
    final data = body['data'];
    if (data is! List) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
  // ---------- helper ----------

  static Future<Map<String, dynamic>> _post(
    Uri uri,
    Map<String, dynamic> payload,
  ) async {
    final response = await http
        .post(
          uri,
          headers: {
            ...ApiConfig.headers,
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));

    Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw Exception(
        'Server mengirim respons tak terduga (kode ${response.statusCode}).',
      );
    }

    final ok = response.statusCode == 200 || response.statusCode == 201;
    if (!ok || body['success'] == false) {
      var pesan =
          (body['message'] ?? 'Gagal mendaftar (kode ${response.statusCode}).')
              .toString();
      // Detail validasi Laravel: {"errors": {"field": ["pesan", ...]}}
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final detail = errors.entries
            .map((e) {
              final v = e.value;
              return v is List ? '${e.key}: ${v.join(', ')}' : '${e.key}: $v';
            })
            .join('\n');
        pesan = '$pesan\n$detail';
      }
      throw Exception(pesan);
    }
    return body;
  }

  static Future<Map<String, dynamic>> _get(Uri uri) async {
    final response = await http
        .get(uri, headers: ApiConfig.headers)
        .timeout(const Duration(seconds: 10));

    Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      // Server membalas HTML (misalnya error 500), bukan JSON.
      throw Exception(
        'Server mengirim respons tak terduga (kode ${response.statusCode}).',
      );
    }

    if (response.statusCode != 200 || body['success'] == false) {
      throw Exception(
        (body['message'] ?? 'Terjadi kesalahan (kode ${response.statusCode}).')
            .toString(),
      );
    }
    return body;
  }
}
