import 'package:flutter/material.dart';
import 'package:resik/theme/app_colors.dart';

import '../b3/warga/b3_info_screen.dart';
import '../home/home_user_screen.dart';
import '../home/info_tps_screen.dart';
import '../home/laporan_screen.dart';
import '../home/riwayat_setor_screen.dart';

/// Tab pada navbar aplikasi warga/PNS.
enum UserTab { home, laporan, bankSampah, infoTps, b3 }

/// Navbar utama warga dengan tombol Home menonjol di tengah.
class UserBottomNav extends StatelessWidget {
  final UserTab aktif;

  const UserBottomNav({super.key, required this.aktif});

  // (tab, ikon nonaktif, ikon aktif, label)
  static const _items = [
    (UserTab.laporan, Icons.assignment_outlined, Icons.assignment, 'Laporan'),
    (UserTab.bankSampah, Icons.store_outlined, Icons.store, 'Bank Sampah'),
    (
      UserTab.infoTps,
      Icons.location_on_outlined,
      Icons.location_on,
      'Info TPS',
    ),
    (
      UserTab.b3,
      Icons.warning_amber_outlined,
      Icons.warning_amber_rounded,
      'B3',
    ),
  ];

  Widget _layar(UserTab tab) {
    switch (tab) {
      case UserTab.laporan:
        return const LaporanScreen();
      case UserTab.bankSampah:
        return const RiwayatSetorScreen();
      case UserTab.home:
        return const HomeUserScreen();
      case UserTab.infoTps:
        return const InfoTpsScreen();
      case UserTab.b3:
        return const B3InfoScreen();
    }
  }

  void _pindah(BuildContext context, UserTab tujuan) {
    if (tujuan == aktif) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => _layar(tujuan)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 96,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomAppBar(
                color: Colors.white,
                elevation: 10,
                height: 64,
                padding: EdgeInsets.zero,
                shape: const CircularNotchedRectangle(),
                notchMargin: 8,
                child: Row(
                  children: [
                    ..._items.take(2).map((item) => _navItem(context, item)),
                    const SizedBox(width: 72),
                    ..._items.skip(2).map((item) => _navItem(context, item)),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: FloatingActionButton(
                    heroTag: 'user_bottom_nav_home',
                    elevation: 6,
                    backgroundColor: AppColors.primary,
                    shape: const CircleBorder(),
                    onPressed: () => _pindah(context, UserTab.home),
                    child: const Icon(
                      Icons.home_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    (UserTab, IconData, IconData, String) item,
  ) {
    final (tab, icon, activeIcon, label) = item;
    final isActive = tab == aktif;
    final color = isActive ? AppColors.primary : Colors.grey;

    return Expanded(
      child: InkWell(
        onTap: () => _pindah(context, tab),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isActive ? activeIcon : icon, size: 24, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
