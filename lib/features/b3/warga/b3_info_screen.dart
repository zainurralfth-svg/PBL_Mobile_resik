// ===================================================================
// 📌 CONTEKAN SIDANG: b3_info_screen.dart
//
// Layar "Sampah B3" buat WARGA. Alur besarnya:
//   1. Layar kebuka -> 🔌 ambil data dari backend (periode + pendaftaran user)
//   2. Ada periode aktif -> 🎨 kartu periode + tombol "Daftar Sekarang" (W2)
//   3. Gak ada periode   -> 🎨 kartu kosong "Belum ada periode B3" (W3)
//   4. Di bawahnya: daftar pendaftaran user, jenis B3, panduan kemas
//
// LEGENDA PENANDA:
//   🔌 = bagian yang nyambung ke BACKEND / data
//   🎨 = bagian yang cuma TAMPILAN (UI)
//   🧠 = bagian LOGIKA (kondisi, state)
//   ⭐ = KEMUNGKINAN BESAR DITANYA DI SIDANG (ada contoh jawabannya)
// ===================================================================

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/b3_model.dart';
import '../../../services/b3_service.dart';
import '../../shared/user_bottom_nav.dart';
import 'b3_detail_screen.dart';
import 'b3_form_screen.dart';
import 'b3_riwayat_screen.dart';
import 'package:resik/theme/app_colors.dart';
import 'b3_panduan_kemas_screen.dart';

// 🎨 BLOK WARNA
// Warna-warna dikasih nama biar gampang dipanggil ulang dan konsisten
// sama desain (W2/W3). Awalan "_" = private, cuma kepake di file ini.
// Warnanya ngambil dari AppColors, jadi kalo ganti tema tinggal ubah di satu tempat.
// Warna mengikuti desain Sampah B3 (W2 / W3)
const Color _hijauTua = AppColors.primary;
const Color _krem = AppColors.pageBg;
const Color _hijauChip = AppColors.cardBg;
const Color _hijauBadge = Color(0xFFCDE8C0);

// ⭐ SIDANG:  pada file ini memakai stataeful widget dikarenakan sistem nya dapat berubah sesuai dengan kondisi servernya 
// (loading -> data muncul / error). Perubahan itu disimpen di variabel state
// dan di-update lewat setState().
/// W2: ada periode dibuka. W3: belum ada periode.
class B3InfoScreen extends StatefulWidget {
  const B3InfoScreen({super.key});

  @override
  State<B3InfoScreen> createState() => _B3InfoScreenState();
}

class _B3InfoScreenState extends State<B3InfoScreen> { //
  // 🧠 BLOK STATE (variabel penentu tampilan)
  // _loading : true -> muncul loading pas habis login 
  // _error   : isi pesan error, null kalo aman
  // _periode : data periode aktif, null kalo gak ada (-> muncul kartu kosong W3)
  // _pendaftaran : list pendaftaran milik user yang login
  bool _loading = true;
  String? _error;
  B3Periode? _periode;
  List<B3Pendaftaran> _pendaftaran = [];

  // 🧠 BLOK INIT
  // initState jalan sekali pas layar pertama dibuka, langsung manggil _muat() tanpa user ngapa ngapain 
  @override
  void initState() {
    super.initState();
    _muat();
  }

  // 🔌 BLOK AMBIL DATA DARI BACKEND  ⭐⭐⭐ (PALING SERING DITANYA)
  //  Panggil 2 API sekaligus: periode aktif & pendaftaran saya
  //  Hasilnya dimasukin ke state -> layar otomatis ke-update
  //  Kalo gagal (internet mati/server error) -> simpan pesan error
  //
  // ⭐ SIDANG: "Gimana data dari backend bisa muncul di layar?"
  // Jawab: lewat B3Service (lapisan service) yang manggil API. Hasilnya diubah
  // jadi objek model (B3Periode, B3Pendaftaran), disimpan di state, lalu setState() bikin Flutter ngegambar ulang layar pake data baru.
  //
  // ⭐ SIDANG: "Kenapa pakai Future.wait?"
  // Jawab: biar 2 API dipanggil barengan (paralel), jadi lebih cepat daripada
  // nunggu satu-satu.
  //
  // ⭐ SIDANG: "Kenapa ada if (!mounted) return;?"
  // Jawab: kalo user keburu pindah layar sebelum data balik, memanggil
  // setState di layar yang udah ditutup bisa bikin error. Jadi dicek dulu.
  Future<void> _muat() async { // FUNGSINYA AMBIL DATA DARI BACKEND PENDAFTARAN DAN PERIODE
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance(); // fungsi ini buat ambil data user  dari peyimpanan HP
      final user =
          jsonDecode(prefs.getString('user_data') ?? '{}')// INI DIAMBIL DARI SHARED DIATAS DATA USER LOKALNYA 
              as Map<String, dynamic>;

      final idDesa = user['id_desa']?.toString(); //AMBIL ID DESA DARI DATA USERNYA 
      final identity = B3Service.userQueryParameters(user);

      final hasil = await Future.wait([ // manggil 2 api sekaligus periode aktif dan pendaftaran saya 
        B3Service.getPeriodeAktif(idDesa: idDesa), // manggil get periode aktif backend 
        B3Service.getPendaftaranSaya(
          userId: identity['user_id']!,// manggil get pendaftran di backend 
          tipe: identity['tipe']!,
        ),
      ]);

      if (!mounted) return; // ini itu fungsinyaPas warga buka menu B3, aplikasi ngambil data dari server. Kalau warganya keburu keluar sebelum datanya selesai, begitu data balik aplikasi ngecek dulu layarnya masih ada atau nggak. Kalau udah nggak ada, prosesnya berhenti biar nggak error
      setState(() {
        _periode = hasil[0] as B3Periode?;
        _pendaftaran = hasil[1] as List<B3Pendaftaran>;//
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  // 🎨 BLOK KERANGKA LAYAR b3
  // Susunan layar dari atas ke bawah: Header -> Tab Daftar/Riwayat -> Konten.
  @override
  Widget build(BuildContext context) { 
    return Scaffold(
      backgroundColor: _krem,
      body: Column(
        children: [
          _buildHeader(context),
          const B3TabSwitch(riwayatAktif: false), // ini karena daftar yang aktif makanya hijau 
          Expanded(
            child: RefreshIndicator( //user bisa tarik kebawah buat resfrsh data manggil muat lgi 
              color: _hijauTua,
              onRefresh: _muat, 
              child: _buildBody(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const B3BottomBar(), //ini navigasi bawah yang ada di semua tampilan warga 
    );
  }

  // 🎨 BLOK HEADER
  // Murni tampilan, gak ada hubungan ke backend.
  Widget _buildHeader(BuildContext context) { //header pada layar b3 
    return Container( 
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gradientStart, AppColors.gradientEnd], // gradasinya 
        ),
      ),
      child: SafeArea(  // biar ga ketututup status bar hp diatas, baterai wifi dll 
        bottom: false,
        child: Padding( 
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded, // ikon segitiga peringatan 
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sampah B3',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pendaftaran penjemputan sampah berbahaya',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🧠 BLOK PENENTU TAMPILAN (LOADING / ERROR / DATA)  ⭐⭐
  // Fungsi ini milih mau nampilin apa berdasarkan state:
  //   - _loading true     -> spinner muter
  //   - _error ada isinya -> ikon awan coret + pesan error + tombol "Coba lagi"
  //   - selain itu        -> tampilan normal (kartu periode, list pendaftaran, dll)
  //
  // ⭐ SIDANG: "Apa yang terjadi kalo internet mati?"
  // Jawab: _muat() nangkep error di catch, isi _error, lalu layar nampilin
  // pesan error + tombol "Coba lagi" yang manggil _muat() ulang.
  Widget _buildBody() {
    if (_loading) {
      return ListView(
        children: const [
          SizedBox(height: 200),
          Center(child: CircularProgressIndicator(color: _hijauTua)),
        ],
      );
    }

    if (_error != null) {// jika koondisi error makan muncul ini
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 120),
          const Icon(Icons.cloud_off_outlined, size: 48, color: _hijauTua),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: _muat,
              child: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    // 🎨 BLOK ISI HALAMAN (kondisi data berhasil dimuat)
    // Urutan dari atas: kartu periode ATAU kartu kosong -> "Pendaftaran Saya"
    // (+ link Lihat Semua ke Riwayat) -> list pendaftaran / pesan kosong
    // -> "Jenis B3 yang Diterima" -> kartu panduan (cuma kalo ada periode).
    // ⭐ SIDANG: "Kapan kartu W2 vs W3 muncul?"
    // Jawab: if (periode != null) -> W2 (ada periode), kalo null -> W3 (kosong).
    final periode = _periode;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (periode != null) _kartuPeriode(periode) else _kartuKosong(), //kalo aktif muncul halaman pendaftaram kalo ga muncul halamannya kosong 
        const SizedBox(height: 20),
        _judulSeksi(
          'Pendaftaran Saya',
          'Lihat Semua', // ini akan mengarahkan ke halaman riwayat pendaftaran 
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const B3RiwayatScreen()),
          ),
        ),
        const SizedBox(height: 8),// jika tidak ada pendaftaran akan muncul ini
        if (_pendaftaran.isEmpty)
          _kartuPutih(
            child: const Text(
              'Anda belum pernah mendaftar B3.',
              style: TextStyle(color: Colors.black54),
            ),
          )
        else
          ..._pendaftaran.map(_itemPendaftaran),// menampilkan daftar pendaftara yang dilakukan user sebelumnya 
        const SizedBox(height: 20),
        const Text(
          'Jenis B3 yang Diterima',// ini menampilkan jenis b3 nya apa ; oli dll
          style: TextStyle(
            color: _hijauTua,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        _jenisB3(),
        if (periode != null) ...[const SizedBox(height: 20), _kartuPanduan()], // dan jika ada periode aktif akan muncul kartus panduan kemas b3
      ],
    );
  }

  // ---------- Kartu periode (W2) ----------

  // 🔌🎨 BLOK KARTU PERIODE daftar dan backend nya  ⭐⭐
  //   - Tombol "Daftar Sekarang" di paling bawah
  // response API yang udah diubah jadi model di b3_model.dart.
  Widget _kartuPeriode(B3Periode p) {
    return _kartuPutih(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, 
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _hijauChip,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.eco_outlined, color: _hijauTua), // ikon daun diatas kiri 
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.judul,
                      style: const TextStyle(
                        color: _hijauTua,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Rute Kec. ${p.kecamatan}', // ini menampilkan kecamatan yang aktif dari backend b3 WC 52
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(p.status),// nampilin status periode dibuka,ditutup,selesai dll dari backend b3 WC 52 BUKA DAN 56 TUTUP
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: p.desa // ini nampilin desa yang dipilih di backend  b3 wc 54
                .map( 
                  (d) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _hijauChip,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      d,
                      style: const TextStyle(
                        color: _hijauTua,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const Divider(height: 24),
          _baris(
            Icons.calendar_today_outlined, // munculin gambar kalender di daftar card 
            'Pendaftaran',
            formatRentang(p.tglBuka, p.tglTutup), // ini ngambil tanggal buka dan tutup dari backend 
          ),
          const SizedBox(height: 12),
          _baris(
            Icons.local_shipping_outlined,// gambar truk di daftar card 
            'Tanggal jemput',
            formatTanggalHari(p.tglJemput),// ambil dari backend tanggal jemput B3 WC 57
          ),
          const SizedBox(height: 12),
          _baris(
            Icons.shopping_bag_outlined, // gambar tas belanja di daftar card 
            'Batas berat per pendaftaran',
            '${formatKg(p.beratMin)} – ${formatKg(p.beratMax)} kg', // ambil dari backend batas berat min dan max 
          ),
          const SizedBox(height: 16),
          // 🧠 BLOK TOMBOL "DAFTAR SEKARANG"  ⭐⭐⭐ (SERING DITANYA)
          // Dua hal penting di tombol ini:
          //  (a) onPressed: kalo p.pendaftaranDibuka true -> klik buka layar
          //      B3FormScreen (sambil ngirim data periode ke form). Kalo false
          //      -> onPressed null, otomatis tombol DISABLED (abu-abu).
          //  (b) Teks tombol berubah sesuai status periode:
          //      dibuka -> "Daftar Sekarang"
          //      Ditutup/Selesai -> "Pendaftaran Ditutup <tgl> <bulan>"
          //      selain itu -> "Pendaftaran belum dibuka"
          //
          // ⭐ SIDANG: "Gimana cara mencegah warga daftar di luar periode?"
          // Jawab: tombolnya dinonaktifkan lewat onPressed: null kalo
          // pendaftaranDibuka false. (Validasi tetap sebaiknya ada di backend juga.)
          //
          // ⭐ SIDANG: "Data dikirim ke form lewat mana?"
          // Jawab: lewat constructor B3FormScreen (idPeriode, desaOptions,
          // beratMin, beratMax, dst), jadi form gak perlu ambil data ulang.
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton( // ini tombol daftar sekarang 
              onPressed: p.pendaftaranDibuka //akan di arahkan form jika pendaftaran dibuka 
                  ? () => Navigator.push( 
                      context,
                      MaterialPageRoute(
                        builder: (_) => B3FormScreen( // ini adalah data periode yang dibawa ke form screen 
                          idPeriode: p.id,
                          periodeLabel: '${p.judul} · Rute Kec. ${p.kecamatan}',
                          tanggalJemput: formatTanggalHari(p.tglJemput),
                          desaOptions: p.desa,
                          beratMin: p.beratMin.toDouble(),
                          beratMax: p.beratMax.toDouble(),
                        ),
                      ),
                    )
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _hijauTua,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                p.pendaftaranDibuka // ini akan menampilkan teks tombol sesuai status periode dari bakend 
                    ? 'Daftar Sekarang'
                    : (p.status == 'Ditutup' || p.status == 'Selesai')
                    ? 'Pendaftaran Ditutup ${p.tglTutup.day} ${formatTanggal(p.tglTutup).split(' ')[1]}'
                    : 'Pendaftaran belum dibuka',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🎨 BLOK kartu periode AKTIF
  // Widget kecil yang bisa dipakai ulang: kotak ikon + label abu-abu + nilai tebal.
  // Dipanggil 3x di kartu periode (tanggal daftar, tanggal jemput, batas berat)
  // supaya kodenya gak ditulis berulang.
  Widget _baris(IconData icon, String label, String nilai) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _hijauChip,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _hijauTua),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              Text(
                nilai,
                style: const TextStyle(
                  color: _hijauTua,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- Kartu kosong (W3) ----------

  // 🎨 BLOK KARTU KOSONG (W3)
  // Tampil kalo gak ada periode aktif (_periode == null): lingkaran kuning
  // berisi ikon kalender + teks "Belum ada periode B3". Ini yang bikin
  // layar tetap informatif walau DLH belum buka pendaftaran.
  Widget _kartuKosong() {
    return _kartuPutih(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFE9E3B5),
                shape: BoxShape.circle, // ;ingkaran ikon belanja 
              ),
              child: const Icon( // ikon belanja 
                Icons.calendar_today_outlined,
                size: 30,
                color: _hijauTua,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Belum ada periode B3',
              style: TextStyle(
                color: _hijauTua,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pendaftaran dibuka oleh DLH per periode.\n'
              'Cek lagi nanti atau lihat riwayat Anda.', // deskripsi 
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Pendaftaran saya ----------

  // 🎨 BLOK JUDUL SEKSI
  // Baris judul (kiri) + link aksi (kanan), misal "Pendaftaran Saya" - "Lihat Semua".
  // Fungsi yang dijalanin pas link diklik dioper lewat parameter onAksi,
  // jadi widget ini bisa dipakai ulang buat seksi lain.
  Widget _judulSeksi(String judul, String aksi, VoidCallback onAksi) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          judul,
          style: const TextStyle(
            color: _hijauTua,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        GestureDetector(
          onTap: onAksi,
          child: Text(
            aksi,
            style: const TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ),
      ],
    );
  }

  // 🔌🎨 BLOK ITEM PENDAFTARAN
  // Satu baris di list "Pendaftaran Saya" (data dari B3Pendaftaran hasil API
  // getPendaftaranSaya): jenis B3, keterangan, badge status, panah.
  // Kalo diklik -> buka B3DetailScreen sambil ngirim id pendaftaran (p.id),
  // nanti layar detail pakai id itu buat ambil data lengkapnya.
  Widget _itemPendaftaran(B3Pendaftaran p) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push( // akan beralih kehalaman detail scree
          context,
          MaterialPageRoute(builder: (_) => B3DetailScreen(idB3: p.id)),
        ),
        child: _kartuPutih(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'B3 · ${p.jenisTeks}',// jenis b3 dri backend pendaftaran php 
                      style: const TextStyle(
                        color: _hijauTua,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.keterangan,  // ini juga diambil dari b3 pendaftaran backend
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(p.status),// status dari backend dijemput atau dll di 
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: _hijauTua),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Jenis B3 ----------

  // BLOK GRID JENIS B3
  // ditulis langsung di kode (hardcode, bukan dari backend). Ditampilin
  // sebagai grid 3 kolom. Tiap jenis dipasangkan (ikon, nama) pakai "record" Dart,
  // diakses lewat j.$1 (ikon) dan j.$2 (nama).
  // shrinkWrap + NeverScrollableScrollPhysics dipakai karena grid ini ada
  // DI DALAM ListView, jadi gak boleh scroll sendiri.
  // ⭐ SIDANG: "Kenapa grid ini gak ambil dari database?"
  // Jawab: jenis B3 yang diterima bersifat tetap, jadi cukup statis di aplikasi.
  Widget _jenisB3() { // kode hardcore  jenis b3 
    const jenis = [
      (Icons.battery_full_rounded, 'Baterai'),
      (Icons.lightbulb_outline_rounded, 'Lampu'),
      (Icons.memory_rounded, 'Elektronik'),
      (Icons.medication_outlined, 'Obat'),
      (Icons.sanitizer_outlined, 'Aerosol'),
    ];

    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.65,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: jenis
          .map(
            (j) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(j.$1, color: _hijauTua, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      j.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _hijauTua,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  // 🎨 BLOK KARTU PANDUAN
  // Kartu "Cara mengemas B3 dengan aman" yang kalo diklik buka layar
  // B3PanduanKemasScreen. Cuma muncul kalo ada periode aktif
  // (lihat kondisi `if (periode != null)` di _buildBody).
  Widget _kartuPanduan() {  
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const B3PanduanKemasScreen()), // kalo diclik akan pindah ke halaman panduan kemasan screen
      ),
      child: _kartuPutih(
        child: Row(
          children: const [
            Icon(Icons.info_outline, color: _hijauTua),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cara mengemas B3 dengan aman',
                    style: TextStyle(
                      color: _hijauTua,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Baca sebelum petugas datang',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: _hijauTua),
          ],
        ),
      ),
    );
  }

  // ---------- Komponen umum ----------

  // 🎨 BLOK KARTU PUTIH (komponen reusable)
  // Pembungkus standar: kotak putih, sudut membulat, bayangan tipis.
  // Dipakai di mana-mana (kartu periode, item pendaftaran, kartu kosong, dll)
  // supaya tampilan seragam dan kodenya gak diulang-ulang.
  // ⭐ SIDANG: "Kenapa bikin fungsi terpisah buat kartu putih?"
  // Jawab: prinsip DRY (Don't Repeat Yourself), tulis sekali, pakai berkali-kali,
  // kalo mau ubah gaya kartu cukup ubah di satu tempat.
  Widget _kartuPutih({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  // 🧠🎨 WARNA STATUS ⭐
  // Label kecil berwarna buat nunjukin status. Warnanya otomatis ikut teks status
  // (pakai switch-case):
  //   hijau  : Dibuka, Diverifikasi
  //   biru   : Dijadwalkan
  //   kuning : Menunggu verifikasi
  //   merah  : Tidak sesuai, Tidak ada di tempat
  //   abu    : status lainnya (default)
  // ⭐ SIDANG: "Status apa aja yang ada di sistem?"
  // Jawab: lihat daftar case di bawah, itu semua status yang ditangani UI.
  Widget _badge(String status) {
    Color bg;
    Color fg;
    switch (status) {
      case 'Dibuka':
      case 'Diverifikasi':
        bg = _hijauBadge;
        fg = _hijauTua;
        break;
      case 'Dijadwalkan':
        bg = const Color(0xFFD6E4F7);
        fg = const Color(0xFF2D5BA3);
        break;
      case 'Menunggu verifikasi':
        bg = const Color(0xFFFFF3CD);
        fg = const Color(0xFF7A5B00);
        break;
      case 'Tidak sesuai':
      case 'Tidak ada di tempat':
        bg = const Color(0xFFFDECEA);
        fg = const Color(0xFFB71C1C);
        break;
      default:
        bg = const Color(0xFFEEEEEE);
        fg = Colors.black54;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// =====================================================================
// Komponen bersama layar B3 (dipakai layar Daftar dan layar Riwayat)
// =====================================================================

// 🧠🎨 BLOK TAB "DAFTAR | RIWAYAT"  ⭐⭐
// Dua tombol tab di bawah header. Parameter riwayatAktif nentuin tab mana
// yang lagi nyala (gradasi hijau, teks putih); tab satunya warna hijau muda.
// Tab yang lagi aktif gak bisa diklik (onTap null), tab satunya bisa buat pindah.
// Pindah layar pakai pushReplacement (ganti layar, bukan numpuk) biar tombol
// back gak panjang tiap user bolak-balik Daftar <-> Riwayat.
//
// ⭐ SIDANG: "Bedanya push dan pushReplacement?"
// Jawab: push nambah layar baru di atas tumpukan (bisa balik pakai back),
// pushReplacement nge-ganti layar sekarang dengan yang baru (layar lama dibuang).
//
// ⭐ SIDANG: "Kenapa tab ini dibikin class terpisah?"
// Jawab: karena dipakai bareng sama layar Riwayat, jadi gak perlu nulis ulang.
/// Pilihan "Daftar | Riwayat" di bagian B3. Yang aktif diberi garis bawah.
/// Berpindah memakai pushReplacement supaya tumpukan layar tidak bertambah.
class B3TabSwitch extends StatelessWidget {
  final bool riwayatAktif;
  final Color warna;

  const B3TabSwitch({
    super.key,
    required this.riwayatAktif,
    this.warna = _hijauTua,
  });

  void _buka(BuildContext context, Widget layar) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => layar),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: _tab(
              context,
              'Daftar',
              Icons.assignment_outlined,
              !riwayatAktif,
              riwayatAktif ? () => _buka(context, const B3InfoScreen()) : null, // ini bakalan ngarah ke halaman daftar kalo tab riwayat aktif 
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _tab(
              context,
              'Riwayat',
              Icons.history_rounded,
              riwayatAktif,
              riwayatAktif
                  ? null
                  : () => _buka(context, const B3RiwayatScreen()), // ini bakal ngarah ke halaman riwayat 
            ),
          ),
        ],
      ),
    );
  }

  // 🎨 Tampilan satu tombol tab: aktif = gradasi + bayangan + teks putih,
  // tidak aktif = hijau muda + teks hijau. AnimatedContainer bikin perubahan
  // warnanya mulus (animasi 200 ms).
  Widget _tab(
    BuildContext context,
    String label,
    IconData icon,
    bool aktif,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: aktif
              ? const LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                )
              : null,
          color: aktif ? null : AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          boxShadow: aktif
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: aktif ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: aktif ? Colors.white : AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🎨 BLOK NAVBAR BAWAH
// Cuma pembungkus yang manggil UserBottomNav dengan tab B3 ditandai aktif.
// Dipisah biar layar Daftar dan Riwayat tinggal pakai B3BottomBar() tanpa
// ngatur ulang.
/// Navbar utama pada layar B3.
class B3BottomBar extends StatelessWidget {
  const B3BottomBar({super.key});

  @override
  Widget build(BuildContext context) => const UserBottomNav(aktif: UserTab.b3);
}