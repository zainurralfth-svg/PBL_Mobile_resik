import 'dart:async';
import 'package:flutter/material.dart';
import 'package:resik/features/b3/warga/b3_info_screen.dart';
import '../../models/b3_model.dart';
import '../../services/b3_service.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import 'qr_barcode_screen.dart';
import 'profile_screen.dart';
import 'withdrawal_screen.dart';
import 'artikel_detail_screen.dart';
import 'artikel_list_screen.dart';
import 'laporan_screen.dart';
import 'riwayat_laporan_screnn.dart';
import 'riwayat_setor_screen.dart';
import 'riwayat_penarikan_screen.dart';
import 'info_tps_screen.dart';
import 'package:intl/intl.dart';
import '../notification/notification_list_screen.dart';

// ✅ TAMBAHKAN IMPORT INI:
import '../shared/jenis_sampah_list_screen.dart';
import 'package:resik/theme/app_colors.dart';

class HomeUserScreen extends StatefulWidget {
  final double? initialSaldo;
  final double? initialTotalSetoran;

  const HomeUserScreen({
    super.key,
    this.initialSaldo,
    this.initialTotalSetoran,
  });

  @override
  State<HomeUserScreen> createState() => _HomeUserScreenState();
}

class _HomeUserScreenState extends State<HomeUserScreen> {
  int _selectedIndex = 0;
  int _unreadCount = 0;

  // ✅ Track bubble set mana yang aktif: 'laporan' | 'bank' | null
  String? _activeBubbleSet;

  // ✅ Track bubble mana yang aktif di dalam set-nya
  String? _activeLaporanBubble; // 'form' | 'riwayat'
  String? _activeBankBubble; // 'setor' | 'penarikan'

  // Variabel & Logic Saldo/Artikel (TETAP SAMA)
  Map<String, dynamic>? _userData;
  String saldoText = "Rp 0";
  String totalSetoranText = "0 Kg";
  bool _isLoadingSaldo = false;
  List<dynamic> _artikelList = [];
  bool _isLoadingArtikel = true;

  // Periode B3 untuk desa warga (dari web). Banner hanya tampil saat status 'Dibuka'.
  B3Periode? _periodeB3;

  Future<void> _handleRefresh() async {
    await _fetchSaldo();
    await _fetchArtikel();
    await _fetchUnreadCount();
    await _fetchPeriodeB3();
  }

  Future<void> _fetchPeriodeB3() async {
    final idDesa = _userData?['id_desa']?.toString();
    if (idDesa == null || idDesa.isEmpty) {
      if (mounted) setState(() => _periodeB3 = null);
      return;
    }
    try {
      final periode = await B3Service.getPeriodeAktif(idDesa: idDesa);
      if (mounted) setState(() => _periodeB3 = periode);
    } catch (e) {
      // Gagal ambil periode -> sembunyikan banner, jangan ganggu halaman Home.
      debugPrint('Error fetch periode B3: $e');
      if (mounted) setState(() => _periodeB3 = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _fetchSaldo();
    _fetchArtikel();
    // ✅ Jika ada data awal dari login, langsung set
    if (widget.initialSaldo != null) {
      setState(() {
        saldoText = "Rp ${widget.initialSaldo!.toInt()}";
        totalSetoranText =
            "${widget.initialTotalSetoran!.toStringAsFixed(1)} Kg";
      });
    } else {
      // Jika tidak, fetch seperti biasa
      _fetchSaldo();
    }
    _fetchArtikel();
  }

  Future<void> _fetchUnreadCount() async {
    if (_userData == null) return;

    try {
      final userIdValue = _userData!['id_masyarakat'] ?? _userData!['id_pns'];
      final prefs = await SharedPreferences.getInstance();
      final userTypeValue = _userData!['tipe'] ?? prefs.getString('user_type');

      if (userIdValue == null ||
          userIdValue.toString().isEmpty ||
          userTypeValue == null ||
          userTypeValue.toString().isEmpty) {
        debugPrint('❌ ID atau tipe pengguna tidak tersedia untuk saldo');
        return;
      }

      final userId = userIdValue.toString();
      final userType = userTypeValue.toString();

      final uri = Uri.parse(
        ApiConfig.baseUrl + '/notifications/unread-count',
      ).replace(queryParameters: {'user_id': userId, 'tipe': userType});

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['status'] == 'success' && mounted) {
          setState(() {
            _unreadCount = result['data']['unread_count'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetch unread count: $e');
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _navigateToPage(String page) {
    Widget targetScreen;
    if (page == 'form') {
      targetScreen = const LaporanScreen();
    } else if (page == 'riwayat') {
      targetScreen = const RiwayatLaporanScreen();
    } else if (page == 'setor') {
      targetScreen = const RiwayatSetorScreen();
    } else if (page == 'penarikan') {
      targetScreen = const RiwayatPenarikanScreen();
    } else if (page == 'b3') {
      targetScreen = const B3InfoScreen();
    } else {
      return;
    }

    Navigator.push(context, MaterialPageRoute(builder: (_) => targetScreen));
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    if (userData != null && mounted) {
      setState(() => _userData = jsonDecode(userData));

      _fetchSaldo();
      _fetchArtikel();
      _fetchUnreadCount();
      _fetchPeriodeB3();
    }
  }

  Future<void> _fetchSaldo() async {
    if (_userData == null) {
      debugPrint("⚠️ _fetchSaldo: _userData masih null!");
      return;
    }

    debugPrint("🔄 Fetching saldo untuk user: ${_userData!['nama']}");

    try {
      final userId = (_userData!['id_masyarakat'] ?? _userData!['id_pns'])
          .toString();
      final userType = _userData!['tipe'];

      final uri = Uri.parse(
        ApiConfig.getSaldo,
      ).replace(queryParameters: {'user_id': userId, 'tipe': userType});

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      // ✅ LOG INI WAJIB ADA - biar kita tahu isi response-nya
      debugPrint("📥 Status Code: ${response.statusCode}");
      debugPrint("📄 RAW Response Body: ${response.body}");

      if (response.statusCode == 200) {
        try {
          final result = jsonDecode(response.body);
          debugPrint("🔍 Parsed Result: $result");

          if (mounted) {
            if (result['status'] == 'success') {
              final data = result['data'];

              // ✅ Cek apakah kunci 'saldo' dan 'total_setoran' ada
              if (data.containsKey('saldo') &&
                  data.containsKey('total_setoran')) {
                // ✅ FIX 1: Parse saldo ke double (bisa String atau num dari JSON)
                final saldoRaw = data['saldo'];
                final saldo = saldoRaw is num
                    ? saldoRaw
                    : double.tryParse(saldoRaw.toString()) ?? 0;

                // ✅ FIX 2: Parse total_setoran ke double (INI YANG ERROR SEBELUMNYA)
                final totalSetoranRaw = data['total_setoran'];
                final totalSetoran = totalSetoranRaw is num
                    ? totalSetoranRaw
                    : double.tryParse(totalSetoranRaw.toString()) ?? 0;

                debugPrint("✅ Saldo: $saldo, Total Setoran: $totalSetoran");

                setState(() {
                  // ✅ Format saldo dengan pemisah ribuan (titik)
                  final formatRupiah = NumberFormat('#,##0', 'id_ID');
                  saldoText = "Rp ${formatRupiah.format(saldo)}";

                  // ✅ Format total_setoran: 1 desimal + "Kg"
                  totalSetoranText = "${totalSetoran.toStringAsFixed(1)} Kg";
                });
              } else {
                debugPrint(
                  "❌ Kunci 'saldo' atau 'total_setoran' tidak ada di response!",
                );
                debugPrint("🔑 Keys yang ada: ${data.keys.toList()}");
              }
            } else {
              debugPrint(
                "❌ API Error: ${result['message'] ?? 'Unknown error'}",
              );
            }
          } else {
            debugPrint("⚠️ Widget tidak mounted, setState() dilewati");
          }
        } catch (jsonError) {
          debugPrint("🚨 JSON Decode Error: $jsonError");
          debugPrint("📄 Response yang gagal di-parse: ${response.body}");
        }
      } else {
        debugPrint(
          "❌ Gagal memuat saldo: HTTP ${response.statusCode} ${response.body}",
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal memuat saldo (HTTP ${response.statusCode})'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("🚨 Exception: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal refresh saldo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _fetchArtikel() async {
    setState(() => _isLoadingArtikel = true);
    try {
      final response = await http
          .get(Uri.parse(ApiConfig.artikel))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200 && mounted) {
        final result = jsonDecode(response.body);
        if (result['status'] == 'success') {
          setState(() {
            _artikelList = result['data'] ?? [];
            _isLoadingArtikel = false;
          });
        } else {
          if (mounted)
            setState(() {
              _artikelList = [];
              _isLoadingArtikel = false;
            });
        }
      }
    } on TimeoutException {
      debugPrint("⏳ Timeout fetch artikel");
      if (mounted) setState(() => _isLoadingArtikel = false);
    } catch (e) {
      debugPrint("❌ Error fetch artikel: $e");
      if (mounted) setState(() => _isLoadingArtikel = false);
    }
  }

  // ✅ Navigasi Bawah. Nomor tab: 0 Beranda, 1 Laporan, 2 Bank Sampah, 3 Info TPS, 4 B3
  void _onNavTap(int index) {
    if (index == 3 || index == 4) {
      setState(() {
        _selectedIndex = 0;
        _activeBubbleSet = null;
        _activeLaporanBubble = null;
        _activeBankBubble = null;
      });
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              index == 3 ? const InfoTpsScreen() : const B3InfoScreen(),
        ),
      ).then((_) {
        if (!mounted) return;
        _fetchPeriodeB3(); // banner B3 bisa berubah setelah warga mendaftar
      });
      return;
    }

    setState(() {
      _selectedIndex = index;

      if (index == 1) {
        _activeBubbleSet = 'laporan';
        _activeBankBubble = null;
      } else if (index == 2) {
        _activeBubbleSet = 'bank';
        _activeLaporanBubble = null;
      } else {
        _activeBubbleSet = null;
        _activeLaporanBubble = null;
        _activeBankBubble = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildHomeContent(),
          // Gelembung melayang di atas navbar (di atas tombol Beranda yang menonjol)
          Positioned(
            left: 0,
            right: 0,
            bottom: 40,
            child: _buildBubbleOverlay(),
          ),
        ],
      ),
      floatingActionButton: _buildHomeButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ==================== BUBBLE TABS & BOTTOM NAV ====================
  Widget _buildBubbleOverlay() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.5),
          end: Offset.zero,
        ).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: _activeBubbleSet == null
          ? const SizedBox.shrink()
          : Container(
              key: ValueKey<String>(_activeBubbleSet!),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _activeBubbleSet == 'laporan'
                  ? _buildLaporanBubbles()
                  : _buildBankSampahBubbles(),
            ),
    );
  }

  // Tombol Beranda bulat di tengah (separuh menonjol keluar bar)
  Widget _buildHomeButton() {
    final aktif = _selectedIndex == 0;
    return SizedBox(
      width: 64,
      height: 64,
      child: FloatingActionButton(
        heroTag: 'fab_beranda',
        elevation: aktif ? 6 : 3,
        backgroundColor: AppColors.primary,
        shape: const CircleBorder(),
        onPressed: () => _onNavTap(0),
        child: Icon(
          aktif ? Icons.home : Icons.home_outlined,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return BottomAppBar(
      color: Colors.white,
      elevation: 10,
      height: 64,
      padding: EdgeInsets.zero,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Row(
        children: [
          _navItem(1, Icons.assignment_outlined, Icons.assignment, 'Laporan'),
          _navItem(2, Icons.store_outlined, Icons.store, 'Bank Sampah'),
          const SizedBox(width: 72), // ruang untuk tombol Beranda
          _navItem(
            3,
            Icons.location_on_outlined,
            Icons.location_on,
            'Info TPS',
          ),
          _navItem(
            4,
            Icons.warning_amber_outlined,
            Icons.warning_amber_rounded,
            'B3',
          ),
        ],
      ),
    );
  }

  Widget _navItem(int id, IconData ikon, IconData ikonAktif, String label) {
    final aktif = _selectedIndex == id;
    final warna = aktif ? AppColors.primary : Colors.grey;
    return Expanded(
      child: InkWell(
        onTap: () => _onNavTap(id),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(aktif ? ikonAktif : ikon, size: 24, color: warna),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: warna,
                fontWeight: aktif ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ Bubble Tabs untuk Laporan
  Widget _buildLaporanBubbles() {
    return Row(
      children: [
        Expanded(
          child: _buildBubble(
            'Sampah Ilegal',
            Icons.add_circle_outline,
            _activeLaporanBubble == 'form',
            () {
              setState(() => _activeLaporanBubble = 'form');
              _navigateToPage('form');
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildBubble(
            'Riwayat',
            Icons.history,
            _activeLaporanBubble == 'riwayat',
            () {
              setState(() => _activeLaporanBubble = 'riwayat');
              _navigateToPage('riwayat');
            },
          ),
        ),
      ],
    );
  }

  // ✅ Bubble Tabs untuk Bank Sampah
  //  Bubble Tabs untuk Bank Sampah (B3 sudah menjadi tab sendiri)
  Widget _buildBankSampahBubbles() {
    return Row(
      children: [
        Expanded(
          child: _buildBubble(
            'Setor',
            Icons.upload_rounded,
            _activeBankBubble == 'setor',
            () {
              setState(() => _activeBankBubble = 'setor');
              _navigateToPage('setor');
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildBubble(
            'Penarikan',
            Icons.download_rounded,
            _activeBankBubble == 'penarikan',
            () {
              setState(() => _activeBankBubble = 'penarikan');
              _navigateToPage('penarikan');
            },
          ),
        ),
      ],
    );
  }

  // ✅ Widget Bubble (Reusable)
  Widget _buildBubble(
    String label,
    IconData icon,
    bool isActive,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          gradient: isActive
              ? const LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                )
              : null,
          color: isActive ? null : AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 6,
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
              size: 18,
              color: isActive ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== KONTEN BERANDA (TIDAK DIUBAH) ====================
  Widget _buildHomeContent() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // ✅ HANYA FOTO PROFIL YANG BISA DIKLIK
          GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );

              // ✅ Reload data ketika kembali dari ProfileScreen
              if (mounted) {
                debugPrint(
                  "🔄 Kembali dari ProfileScreen, reloading home data...",
                );
                _loadUserData();
              }
            },
            child: CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white,
              backgroundImage: _userData?['foto'] != null
                  ? NetworkImage(_userData!['foto'])
                  : null,
              child: _userData?['foto'] == null
                  ? const Icon(
                      Icons.person,
                      size: 40,
                      color: AppColors.primaryDark,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),

          // TEKS TIDAK BISA DIKLIK (tidak ada GestureDetector)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selamat Datang, Sobat Resik',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  _userData?['nama'] ?? 'User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // ✅ AREA ICON (terpisah)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ✅ ICON NOTIFIKASI DENGAN BADGE COUNTER (AREA TAP LEBIH BESAR)
              Stack(
                clipBehavior: Clip.none, // ← Badge tidak terpotong
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationListScreen(),
                        ),
                      ).then((_) => _fetchUnreadCount());
                    },
                    borderRadius: BorderRadius.circular(
                      30,
                    ), // ← Ripple berbentuk lingkaran
                    child: Padding(
                      padding: const EdgeInsets.all(8), // ← PERBESAR AREA TAP!
                      child: const Icon(
                        Icons.notifications_none,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                  if (_unreadCount > 0)
                    Positioned(
                      right: 2, // ← Geser sedikit ke kiri agar tidak menutupi
                      top: 2, // ← Geser sedikit ke bawah agar tidak menutupi
                      child: IgnorePointer(
                        // ← Badge TIDAK menghalangi klik!
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            _unreadCount > 99 ? '99+' : _unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              // ✅ ICON QR BARCODE
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const QrBarcodeScreen()),
                ),
                child: const Icon(Icons.qr_code, color: Colors.white, size: 30),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ✅ WIDGET KHUSUS BANNER B3
  // Tampil hanya kalau admin sudah membuat periode untuk desa warga dan
  // statusnya 'Dibuka'. Saat belum dibuka atau sudah ditutup, banner hilang.
  Widget _buildB3Banner() {
    final periode = _periodeB3;
    if (periode == null || periode.status != 'Dibuka') {
      return const SizedBox.shrink();
    }
    final sampai = DateFormat('d MMM yyyy').format(periode.tglTutup);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.pageBg, // Warna hijau sangat muda (background)
        borderRadius: BorderRadius.circular(12),
        // Menggunakan border solid sebagai alternatif karena package dotted_border belum ada
        border: Border.all(color: AppColors.primaryLight, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.eco, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pendaftaran B3 dibuka',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Daftar sebelum $sampai',
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _navigateToPage('b3'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: Size.zero,
            ),
            child: const Text(
              'Daftar',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildInfoCard(
                      'Saldo',
                      'Rp 0',
                      Icons.account_balance_wallet,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoCard(
                      'Total Setoran',
                      '0 Kg',
                      Icons.shopping_bag,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WithdrawalScreen(),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // ASSET GAMBAR SENDIRI
                        Image.asset(
                          'assets/images/money_home1.png',
                          width: 32,
                          height: 32,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Tarik Saldo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // ✅ TAMBAHKAN BANNER B3 DI SINI
              _buildB3Banner(),
              if (_periodeB3?.status == 'Dibuka') const SizedBox(height: 24),

              // ✅ ARTIKEL EDUKASI
              _buildSectionTitle(
                'Artikel Edukasi',
                onViewAll: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ArtikelListScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _isLoadingArtikel
                  ? const Center(child: CircularProgressIndicator())
                  : _buildArtikelList(),

              const SizedBox(height: 24),

              // ✅ JENIS SAMPAH - dengan callback onViewAll
              _buildSectionTitle(
                'Jenis Sampah',
                onViewAll: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const JenisSampahListScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildJenisSampahGrid(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 28),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontFamily: 'Montserrat',
            ),
          ),
          const SizedBox(height: 4),
          _isLoadingSaldo
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  title == 'Saldo' ? saldoText : totalSetoranText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                    fontFamily: 'Montserrat',
                  ),
                ),
        ],
      ),
    );
  }

  // ✅ FIX: Method ini sekarang menerima callback onViewAll
  Widget _buildSectionTitle(String title, {VoidCallback? onViewAll}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDark,
        ),
      ),
      TextButton(
        onPressed: onViewAll, // ✅ Gunakan callback dari parameter
        child: const Text(
          'Lihat Semua',
          style: TextStyle(color: AppColors.primary),
        ),
      ),
    ],
  );

  Widget _buildArtikelList() {
    if (_artikelList.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.article_outlined, size: 40, color: Colors.grey[300]),
              const SizedBox(height: 8),
              Text(
                'Belum ada artikel',
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: _artikelList.length,
        itemBuilder: (context, index) {
          final artikel = _artikelList[index] as Map<String, dynamic>;
          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ArtikelDetailScreen(artikel: artikel),
                ),
              );
            },
            child: Container(
              width: 200,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ GAMBAR DENGAN GRADIENT OVERLAY
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                        child: Image.network(
                          ApiConfig.imageUrl(artikel['foto']),
                          height: 130,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                height: 130,
                                color: Colors.grey.shade200,
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 40,
                                  color: Colors.grey[400],
                                ),
                              ),
                        ),
                      ),
                      // Gradient overlay di bawah gambar
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 50,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.5),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // JUDUL ARTIKEL
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            artikel['judul'] ?? '',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          // Tanggal di kiri & Tombol Baca di kanan
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Tanggal di kiri
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 10,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _formatTanggalLengkap(artikel['tanggal']),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                              // Tombol Baca di kanan
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primary,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Baca',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 9,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // TAMBAHKAN METHOD INI DI KELAS YANG SAMA
  String _formatTanggalLengkap(dynamic dateString) {
    if (dateString == null || dateString.toString().isEmpty) return '-';
    final dateStr = dateString.toString().trim();

    try {
      DateTime? date;

      if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(dateStr)) {
        date = DateTime.parse(dateStr.split(' ')[0]);
      } else if (RegExp(r'^\d{2}-\d{2}-\d{4}$').hasMatch(dateStr)) {
        final parts = dateStr.split('-');
        date = DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      }

      if (date == null) return dateStr;

      // Format lengkap: "13 Juli 2026"
      final months = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

  Widget _buildJenisSampahGrid() => GridView.count(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 4,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.8,
    children: [
      // ✅ TAMBAHKAN ITEM B3
      _buildJenisSampahItem('B3', Icons.eco),
      _buildJenisSampahItem('Minyak', Icons.local_drink),
      _buildJenisSampahItem('Kertas', Icons.description),
      _buildJenisSampahItem('Logam', Icons.build),
      _buildJenisSampahItem('Kaca', Icons.camera),
      _buildJenisSampahItem('Kardus', Icons.inventory),
      _buildJenisSampahItem('Lainnya', Icons.category),
    ],
  );

  Widget _buildJenisSampahItem(String label, IconData icon) => Column(
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(icon, size: 32, color: AppColors.primary),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: const TextStyle(fontSize: 10),
        textAlign: TextAlign.center,
      ),
    ],
  );
}
