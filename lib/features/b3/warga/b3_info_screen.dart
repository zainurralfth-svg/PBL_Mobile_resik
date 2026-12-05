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

// Warna mengikuti desain Sampah B3 (W2 / W3)
const Color _hijauTua = AppColors.primary;
const Color _krem = AppColors.pageBg;
const Color _hijauChip = AppColors.cardBg;
const Color _hijauBadge = Color(0xFFCDE8C0);

/// Layar "Sampah B3" untuk warga.
/// W2: ada periode dibuka. W3: belum ada periode.
class B3InfoScreen extends StatefulWidget {
  const B3InfoScreen({super.key});

  @override
  State<B3InfoScreen> createState() => _B3InfoScreenState();
}

class _B3InfoScreenState extends State<B3InfoScreen> {
  bool _loading = true;
  String? _error;
  B3Periode? _periode;
  List<B3Pendaftaran> _pendaftaran = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final user =
          jsonDecode(prefs.getString('user_data') ?? '{}')
              as Map<String, dynamic>;

      final idDesa = user['id_desa']?.toString();
      final userId = (user['id_masyarakat'] ?? user['id_pns'] ?? '').toString();
      final tipe = (user['tipe'] ?? '').toString();

      final hasil = await Future.wait([
        B3Service.getPeriodeAktif(idDesa: idDesa),
        B3Service.getPendaftaranSaya(userId: userId, tipe: tipe),
      ]);

      if (!mounted) return;
      setState(() {
        _periode = hasil[0] as B3Periode?;
        _pendaftaran = hasil[1] as List<B3Pendaftaran>;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _krem,
      body: Column(
        children: [
          _buildHeader(context),
          const B3TabSwitch(riwayatAktif: false),
          Expanded(
            child: RefreshIndicator(
              color: _hijauTua,
              onRefresh: _muat,
              child: _buildBody(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const B3BottomBar(),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
        ),
      ),
      child: SafeArea(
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
                  Icons.warning_amber_rounded,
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

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        children: const [
          SizedBox(height: 200),
          Center(child: CircularProgressIndicator(color: _hijauTua)),
        ],
      );
    }

    if (_error != null) {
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

    final periode = _periode;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (periode != null) _kartuPeriode(periode) else _kartuKosong(),
        const SizedBox(height: 20),
        _judulSeksi(
          'Pendaftaran Saya',
          'Lihat Semua',
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const B3RiwayatScreen()),
          ),
        ),
        const SizedBox(height: 8),
        if (_pendaftaran.isEmpty)
          _kartuPutih(
            child: const Text(
              'Anda belum pernah mendaftar B3.',
              style: TextStyle(color: Colors.black54),
            ),
          )
        else
          ..._pendaftaran.map(_itemPendaftaran),
        const SizedBox(height: 20),
        const Text(
          'Jenis B3 yang Diterima',
          style: TextStyle(
            color: _hijauTua,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        _jenisB3(),
        if (periode != null) ...[const SizedBox(height: 20), _kartuPanduan()],
      ],
    );
  }

  // ---------- Kartu periode (W2) ----------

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
                child: const Icon(Icons.eco_outlined, color: _hijauTua),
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
                      'Rute Kec. ${p.kecamatan}',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(p.status),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: p.desa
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
            Icons.calendar_today_outlined,
            'Pendaftaran',
            formatRentang(p.tglBuka, p.tglTutup),
          ),
          const SizedBox(height: 12),
          _baris(
            Icons.local_shipping_outlined,
            'Tanggal jemput',
            formatTanggalHari(p.tglJemput),
          ),
          const SizedBox(height: 12),
          _baris(
            Icons.shopping_bag_outlined,
            'Batas berat per pendaftaran',
            '${formatKg(p.beratMin)} – ${formatKg(p.beratMax)} kg',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: p.pendaftaranDibuka
                  ? () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => B3FormScreen(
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
                p.pendaftaranDibuka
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
                shape: BoxShape.circle,
              ),
              child: const Icon(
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
              'Cek lagi nanti atau lihat riwayat Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Pendaftaran saya ----------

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

  Widget _itemPendaftaran(B3Pendaftaran p) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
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
                      'B3 · ${p.jenisTeks}',
                      style: const TextStyle(
                        color: _hijauTua,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.keterangan,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(p.status),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: _hijauTua),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Jenis B3 ----------

  Widget _jenisB3() {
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

  Widget _kartuPanduan() {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const B3PanduanKemasScreen()),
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
              riwayatAktif ? () => _buka(context, const B3InfoScreen()) : null,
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
                  : () => _buka(context, const B3RiwayatScreen()),
            ),
          ),
        ],
      ),
    );
  }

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

/// Navbar utama pada layar B3.
class B3BottomBar extends StatelessWidget {
  const B3BottomBar({super.key});

  @override
  Widget build(BuildContext context) => const UserBottomNav(aktif: UserTab.b3);
}
