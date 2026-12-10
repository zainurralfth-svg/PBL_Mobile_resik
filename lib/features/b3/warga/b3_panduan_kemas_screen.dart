// lib/features/b3/warga/b3_panduan_kemas_screen.dart
//
// Panduan "Cara mengemas B3 dengan aman" untuk warga.
// Halaman informasi statis (tanpa API). Dibuka dari kartu di b3_info_screen.dart.

import 'package:flutter/material.dart';
import 'package:resik/theme/app_colors.dart';

class B3PanduanKemasScreen extends StatelessWidget { 
  const B3PanduanKemasScreen({super.key});

  static const _umum = <String>[ // ATURAN UMUM 
    'Pisahkan B3 dari sampah organik dan anorganik. Jangan dimasukkan ke kantong sampah rumah tangga.',
    'Jangan mencampur jenis B3 dalam satu wadah, misalnya cat dengan baterai.',
    'Gunakan wadah yang kuat dan tertutup rapat. Ikat atau lakban supaya tidak terbuka saat diangkat.',
    'Tulis isi di luar kemasan, misalnya "Baterai bekas" atau "Lampu neon".',
    'Simpan jauh dari anak-anak, hewan, api, dan sumber panas sampai petugas datang.',
    'Cuci tangan dengan sabun setelah menyentuh barang B3.',
  ];

  static const _jenis = <_PanduanJenis>[
    _PanduanJenis(
      judul: 'Baterai bekas dan aki',
      ikon: Icons.battery_charging_full_rounded,
      langkah: [
        'Taruh di wadah kering yang tidak berbahan logam.',
        'Tutup bagian kutub (+ dan −) dengan selotip isolasi supaya tidak korslet.',
        'Jangan dibongkar, ditusuk, atau dibakar.',
        'Baterai yang bocor atau menggembung jangan disentuh langsung, pakai sarung tangan.',
        'Aki: letakkan tegak, jangan dimiringkan supaya cairan tidak tumpah.',
      ],
    ),
    _PanduanJenis(
      judul: 'Lampu neon dan lampu hemat energi',
      ikon: Icons.lightbulb_outline_rounded,
      langkah: [
        'Masukkan kembali ke kardus aslinya, atau bungkus dengan koran tebal.',
        'Jangan dipatahkan dan jangan ditumpuk di bawah barang berat.',
        'Kalau lampu pecah: buka jendela, jauhkan anak-anak, dan jangan memakai penyedot debu.',
        'Kumpulkan pecahan dengan kertas tebal dan sarung tangan, lalu masukkan ke wadah tertutup.',
      ],
    ),
    _PanduanJenis(
      judul: 'Elektronik bekas',
      ikon: Icons.memory_rounded,
      langkah: [
        'Jangan dibongkar sendiri.',
        'Lepaskan baterainya dan kemas terpisah sebagai baterai bekas.',
        'Bungkus agar bagian kaca atau layar tidak pecah.',
      ],
    ),
    _PanduanJenis(
      judul: 'Obat kedaluwarsa',
      ikon: Icons.medication_outlined,
      langkah: [
        'Biarkan di kemasan aslinya, jangan dihancurkan atau dilarutkan.',
        'Jangan dibuang ke toilet atau wastafel.',
        'Coret nama dan identitas pada label bila ada.',
      ],
    ),
    _PanduanJenis(
      judul: 'Cat, oli, pelarut, dan aerosol',
      ikon: Icons.format_paint_outlined,
      langkah: [
        'Biarkan di wadah aslinya dan tutup rapat.',
        'Kalau wadah bocor, masukkan seluruhnya ke wadah lain yang lebih besar dan tertutup.',
        'Jangan menuang ke selokan atau tanah.',
        'Kaleng aerosol jangan ditusuk, dipanaskan, atau dekat api.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _banner(),
                const SizedBox(height: 16),
                _judul('Aturan umum'),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < _umum.length; i++)
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: i == _umum.length - 1 ? 0 : 10,
                          ),
                          child: _butir(_umum[i]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _judul('Panduan per jenis'),
                for (final j in _jenis) ...[
                  _kartuJenis(j),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                _judul('Saat hari penjemputan'),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _butir(
                        'Siapkan kemasan di depan rumah pada tanggal penjemputan periode Anda.',
                      ),
                      const SizedBox(height: 10),
                      _butir(
                        'Pastikan Anda atau keluarga bisa ditemui. Kalau petugas tidak menemukan Anda, penjemputan ditandai "Tidak ada di tempat".',
                      ),
                      const SizedBox(height: 10),
                      _butir(
                        'Petugas menimbang atau mengukur barang dan mencatat jumlah per jenis. Nilai saldo dihitung setelah admin memverifikasi.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _larangan(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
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
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cara Mengemas B3',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Panduan aman sebelum penjemputan',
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

  Widget _banner() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.b3Bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.warning_amber_rounded, color: AppColors.b3, size: 22),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Limbah B3 (bahan berbahaya dan beracun) bisa mencemari tanah dan air '
            'serta berbahaya bagi kesehatan. Kemas dengan benar supaya aman bagi Anda dan petugas.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _judul(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 2),
    child: Text(
      t,
      style: const TextStyle(
        color: AppColors.primaryDark,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _kartu({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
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
    child: child,
  );

  Widget _butir(String teks) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 2),
        child: Icon(
          Icons.check_circle_outline,
          size: 16,
          color: AppColors.success,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          teks,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );

  Widget _kartuJenis(_PanduanJenis j) => Container(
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
    child: Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: Icon(j.ikon, color: AppColors.primary),
        title: Text(
          j.judul,
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.primary,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < j.langkah.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == j.langkah.length - 1 ? 0 : 8,
              ),
              child: _butir(j.langkah[i]),
            ),
        ],
      ),
    ),
  );

  Widget _larangan() => Container( 
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.dangerBg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.block, color: AppColors.danger, size: 18),
            SizedBox(width: 8),
            Text(
              'Jangan lakukan',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        Text(
          '• Membuang B3 ke tempat sampah biasa, selokan, sungai, atau tanah.\n'
          '• Membakar B3.\n'
          '• Membongkar baterai, lampu, atau elektronik.\n'
          '• Menyimpan B3 dalam botol bekas minuman.',
          style: TextStyle(
            fontSize: 12.5,
            height: 1.6,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

class _PanduanJenis {
  final String judul;
  final IconData ikon;
  final List<String> langkah;
  const _PanduanJenis({
    required this.judul,
    required this.ikon,
    required this.langkah,
  });
}
