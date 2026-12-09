import 'package:flutter/material.dart';
import '../../../config/api_config.dart';
import 'b3_ditandai_dijemput_screen.dart';
import 'b3_tidak_ada_sheet.dart';
import 'package:resik/theme/app_colors.dart';

// Ini seperti halaman "tanpa otak" yang hanya menampilkan titipan.
// StatelessWidget = data tidak berubah di dalam halaman ini.
// Halaman ini menerima satu objek dataWarga (boleh null) dari halaman Daftar.
class B3DetailJemputScreen extends StatelessWidget {
  final Map<String, dynamic>? dataWarga;
  const B3DetailJemputScreen({super.key, this.dataWarga});

  // Ini seperti "panggilan singkat" untuk nama warga.
  // Kalau nama tidak ada (null), pakai default 'Warga RESIK'.
  // Dibuat getter supaya tidak menulis ulang logika ini berkali-kali.
  String get _nama => dataWarga?['masyarakat']?['name']?.toString() ?? 'Warga RESIK';

  /// Logika "tidak ada di tempat" (alasan, foto, kirim ke server) ada di
  /// [B3TidakAdaSheet]. Di sini hanya membuka sheet dan menangani hasilnya.
  //
  // Ini seperti pintu darurat "warga tidak ada":
  // buka sheet -> tunggu user memilih -> kalau berhasil (true) -> snackbar ->
  // tutup halaman dengan mengembalikan 0.0 sebagai sinyal "ada perubahan".
  // 0.0 BUKAN berat aktual — hanya penanda agar daftar refresh.
  Future<void> _tandaiTidakAda(BuildContext context) async {
    final berhasil = await B3TidakAdaSheet.show(
      context,
      idTask: dataWarga?['id'],
      nama: _nama,
    );
    if (berhasil != true || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ditandai tidak ada di tempat.')),
    );
    Navigator.pop(context, 0.0); // non-null -> daftar warga refresh
  }

  // Ini seperti pintu utama "warga dijemput":
  // buka form input -> tunggu hasil (double berat) -> kalau berhasil,
  // TERUSKAN hasil ke Daftar lewat pop berantai supaya Daftar tahu harus refresh.
  Future<void> _tandaiDijemput(
    BuildContext context,
    List<Map<String, dynamic>> items,
  ) async {
    final hasil = await Navigator.push<double>(
      context,
      MaterialPageRoute(
        builder: (_) => B3DitandaiDijemputScreen(
          idTask: dataWarga?['id'],
          nama: dataWarga?['masyarakat']?['name']?.toString() ?? 'Warga',
          estimasiKg: double.tryParse(
                '${dataWarga?['berat_dijemput'] ?? dataWarga?['est_berat']}',
              ) ??
              0.0,
          items: items,
        ),
      ),
    );
    if (hasil != null && context.mounted) {
      Navigator.pop(context, hasil);
    }
  }

  // Ini seperti penerjemah angka:
  // angka bulat 4.0 -> "4"; angka desimal 2.5 -> "2,5" (format Indonesia).
  // static = milik class, bisa dipanggil tanpa membuat objek.
  static String _f(dynamic v) {
    final n = double.tryParse('$v') ?? 0;
    return n % 1 == 0 ? n.toInt().toString() : n.toString().replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    // Ini seperti menyiapkan daftar barang dengan aman:
    // data JSON tipenya bebas -> dipaksa jadi list Map, null -> list kosong.
    final items = ((dataWarga?['items'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // Menggabungkan label barang jadi satu kalimat:
    // ["Oli", "Baterai"] -> "Oli, Baterai". Kalau kosong -> "Limbah B3".
    final jenisB3 = items.isEmpty
        ? 'Limbah B3'
        : items.map((i) => '${i['jenis_b3']}').join(', ');

    // Menghitung jumlah per item, mis. "Oli 2 kg" per baris.
    // Coba jumlah_petugas dulu, kalau tidak ada baru jumlah.
    final jumlahText = items.isEmpty
        ? '-'
        : items.map((i) {
            final jml = double.tryParse('${i['jumlah_petugas']}') ??
                double.tryParse('${i['jumlah']}');
            final sat = (i['satuan'] ?? '').toString();
            return jml != null
                ? '${i['jenis_b3']} ${_f(jml)} $sat'.trim()
                : '${i['jenis_b3']}';
          }).join('\n'); 

    // Menghitung estimasi: "4 kg + 2 liter" (hanya tampil kalau > 0).
    final estKg = double.tryParse('${dataWarga?['est_berat']}') ?? 0;
    final estLt = double.tryParse('${dataWarga?['est_liter']}') ?? 0;
    final estimasiText = [
      if (estKg > 0) '${_f(estKg)} kg',
      if (estLt > 0) '${_f(estLt)} liter',
    ].join(' + ');

    // Menghitung jumlah AKTUAL yang sudah dijemput (kg + liter).
    // Hanya tampil kalau ada isinya.
    final aktualKg = double.tryParse('${dataWarga?['berat_dijemput']}') ?? 0;
    final aktualLt = double.tryParse('${dataWarga?['liter_dijemput']}') ?? 0;
    final aktualText = [
      if (aktualKg > 0) '${_f(aktualKg)} kg',
      if (aktualLt > 0) '${_f(aktualLt)} liter',
    ].join(' + ');

    // Menggabungkan alasan + catatan "tidak ada" jadi satu kalimat.
    // Buang yang null/kosong, gabung dengan ". ".
    final statusDb = dataWarga?['status_db'];
    final tidakAdaText = [
      dataWarga?['alasan_tidak_ada_label'],
      dataWarga?['catatan_tidak_ada'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join('. ');

    // Menyiapkan bahan tampilan: URL foto & ATURAN TOMBOL (business rule).
    // Aturan ini mencegah aksi tidak sah (mis. menjemput padahal belum waktunya).
    final foto = ApiConfig.imageUrl(dataWarga?['foto_bukti']?.toString());
    final sudahDijemput = statusDb == 'menunggu_verifikasi';
    final bisaDijemput = dataWarga?['bisa_dijemput'] == true;
    final terkunci = !bisaDijemput || statusDb == 'diverifikasi';
    final bolehTandaiTidakAda = bisaDijemput &&
        const ['terdaftar', 'dijadwalkan', 'tidak_ada_di_tempat'].contains(statusDb);

    // Memasang atap + tombol back.
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Detail Penjemputan',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          // Membuka map dokumen: konten bisa digeser ke bawah kalau panjang.
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kartu identitas di bagian atas: ikon orang + nama + telepon.
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: AppColors.cardBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dataWarga?['no_telepon']?.toString() ?? '-',
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Color(0xFFEEEEEE), thickness: 1),
                    const SizedBox(height: 12),

                    // Daftar isi dokumen: baris-baris detail.
                    // Beberapa baris hanya muncul kondisional (kalau datanya ada).
                    _buildDetailRow(
                      icon: Icons.location_on_outlined,
                      title: 'Alamat',
                      value: dataWarga?['alamat']?.toString() ?? '-',
                    ),
                    _buildDetailRow(
                      icon: Icons.battery_charging_full_rounded,
                      title: 'Jenis B3',
                      value: jenisB3,
                    ),
                    _buildDetailRow(
                      icon: Icons.inventory_2_outlined,
                      title: 'Jumlah barang',
                      value: jumlahText,
                    ),
                    _buildDetailRow(
                      icon: Icons.scale_outlined,
                      title: 'Perkiraan',
                      value: estimasiText.isEmpty ? '-' : estimasiText,
                    ),
                    // Baris KONDISIONAL: hanya muncul kalau ada jumlah aktual.
                    if (aktualText.isNotEmpty)
                      _buildDetailRow(
                        icon: Icons.scale,
                        title: 'Jumlah aktual',
                        value: aktualText,
                      ),
                    // Baris KONDISIONAL: hanya muncul kalau status "tidak_ada_di_tempat".
                    if (statusDb == 'tidak_ada_di_tempat')
                      _buildDetailRow(
                        icon: Icons.person_off_outlined,
                        title: 'Tidak ada di tempat',
                        value: tidakAdaText.isEmpty ? '-' : tidakAdaText,
                      ),
                    _buildDetailRow(
                      icon: Icons.note_alt_outlined,
                      title: 'Keterangan',
                      value: dataWarga?['catatan_verifikasi']?.toString() ??
                          'Tidak ada catatan',
                      isLast: foto.isEmpty,
                    ),
                    // Foto bukti: hanya tampil kalau ada foto.
                    // Kalau gambar gagal dimuat, tampilkan teks pengganti.
                    if (foto.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Foto bukti',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          foto,
                          width: double.infinity,
                          height: 180,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            height: 60,
                            child: Center(
                              child: Text(
                                'Foto tidak dapat dimuat',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Tombol aksi yang DIKUNCI sesuai aturan.
          // Kalau terkunci -> tombol disabled (null). Teks tombol juga dinamis.
          // Tombol "Tidak Ada" hanya muncul kalau diizinkan.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.pageBg),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: terkunci ? null : () => _tandaiDijemput(context, items),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        disabledBackgroundColor: Colors.grey,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        !bisaDijemput
                            ? 'Bisa dijemput mulai ${dataWarga?['mulai_jemput'] ?? '-'}'
                            : sudahDijemput
                                ? 'Perbarui Data Penjemputan'
                                : 'Tandai Dijemput',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  // Tombol "Tidak Ada" HANYA muncul kalau diizinkan ("..." = spread).
                  if (bolehTandaiTidakAda) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _tandaiTidakAda(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade700),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Tidak Ada di Tempat',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Ini seperti "cetakan" baris detail yang bisa dipakai berulang.
  // Satu cetakan: ikon kecil + judul abu-abu + nilai tebal + garis
  // (kecuali baris terakhir). Dipakai berkali-kali -> hindari duplikasi kode.
  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                if (!isLast)
                  const Divider(color: Color(0xFFEEEEEE), thickness: 1, height: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}