// lib/features/b3/warga/b3_terkirim_screen.dart
//
// W6 · Pendaftaran Terkirim (warga) — TAMPILAN SAJA.
// Nomor pendaftaran & status masih contoh (belum dari backend).
// Alur: W5 Konfirmasi -> [W6 Terkirim] -> Riwayat B3 / Beranda

import 'package:flutter/material.dart';

import 'b3_form_screen.dart' show B3FormData;
import 'b3_riwayat_screen.dart';
import 'package:resik/theme/app_colors.dart';

// Layar sukses setelah pendaftaran terkirim. StatelessWidget: tidak punya
// state, semua data datang lewat constructor.
class B3TerkirimScreen extends StatelessWidget {
  // Data isian form (jenis, berat, tanggal jemput, dst.) yang dibawa dari layar
  // Konfirmasi.
  /// Kalau tidak diisi, dipakai data contoh (bisa dibuka sendiri).
  final B3FormData data;

  // Nomor pendaftaran dari server; Konfirmasi mengirimnya dari
  // hasil['no_pendaftaran'].
  /// Contoh. Nanti diisi dari response backend.
  final String noPendaftaran;
  final String status;

  // Semua parameter punya nilai default, jadi layar bisa dibuka sendiri untuk
  // uji tampilan.
  const B3TerkirimScreen({
    super.key,
    this.data = const B3FormData(),
    this.noPendaftaran = '#B3-00021',
    this.status = 'Terdaftar',
  });

  // Warna diambil dari AppColors supaya konsisten di seluruh aplikasi.
  static const _green = AppColors.primary;
  static const _greenDark = AppColors.primaryDark;
  static const _cream = AppColors.cardBg;
  static const _card = AppColors.pageBg;
  static const _badgeBg = AppColors.cardBg;

  // Susunan layar: bagian atas bisa di-scroll (ikon, judul, tanggal jemput,
  // kartu ringkasan), dua tombol tetap di bawah.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 56, 16, 16),
                child: Column(
                  children: [
                    // Ikon centang besar.
                    _checkIcon(),
                    const SizedBox(height: 22),
                    const Text(
                      'Pendaftaran Terkirim',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _greenDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Petugas DLH akan menjemput pada',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: _greenDark.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      // Tanggal jemput berasal dari data form, bukan dari
                      // server.
                      data.tanggalJemput,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: _greenDark,
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Kartu ringkasan: nomor pendaftaran, badge status, jenis
                    // dan perkiraan berat.
                    _summaryCard(),
                  ],
                ),
              ),
            ),
            // Dua tombol di bawah: Lihat Status dan Kembali ke Beranda.
            _actions(context),
          ],
        ),
      ),
    );
  }

  // Dua lingkaran bertumpuk (luar transparan, dalam hijau) dengan ikon centang
  // putih.
  Widget _checkIcon() {
    return Container(
      width: 124,
      height: 124,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _green.withValues(alpha: 0.12),
      ),
      child: Container(
        width: 92,
        height: 92,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: _green),
        child: const Icon(Icons.check_rounded, size: 52, color: Colors.white),
      ),
    );
  }

  // Kartu ringkasan hasil pendaftaran.
  Widget _summaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No. Pendaftaran',
                      style: TextStyle(
                        fontSize: 11,
                        color: _greenDark.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      // Menampilkan nomor pendaftaran (contoh: #B3-00043).
                      noPendaftaran,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _greenDark,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _badgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  // Teks badge status; defaultnya 'Terdaftar'.
                  status,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _greenDark,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _greenDark.withValues(alpha: 0.1)),
          ),
          Row(
            children: [
              const Icon(Icons.recycling_rounded, size: 18, color: _green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  // Ringkasan jenis B3 dan perkiraan berat dari data form (string
                  // interpolation).
                  '${data.jenisText} · Est. ${data.beratText}',
                  style: const TextStyle(fontSize: 12.5, color: _greenDark),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Dua tombol aksi di bagian bawah layar.
  Widget _actions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      color: _cream,
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                // pushAndRemoveUntil: buka Riwayat lalu hapus layar di bawahnya
                // sampai layar pertama, jadi tombol Back tidak kembali ke
                // Form/Konfirmasi.
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const B3RiwayatScreen()),
                  (route) => route.isFirst,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: const Text(
                'Lihat Status',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              // Sementara: tutup semua halaman B3, balik ke halaman pertama.
              // popUntil: tutup semua layar sampai layar pertama (Beranda).
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              style: OutlinedButton.styleFrom(
                foregroundColor: _greenDark,
                backgroundColor: _card,
                side: BorderSide(color: _green.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: const Text(
                'Kembali ke Beranda',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
