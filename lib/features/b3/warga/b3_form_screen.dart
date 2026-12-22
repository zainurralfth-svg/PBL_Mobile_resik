import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'b3_konfirmasi_screen.dart';
import '../../../services/b3_service.dart';
import 'package:resik/theme/app_colors.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

/// Data isian form. Dioper ke W5 supaya ringkasannya sama dengan isian.
class B3FormData {
  final int idPeriode;
  final String periodeLabel;
  final String tanggalJemput;
  final List<String> jenis;

  /// Perkiraan berat (kg). 0 = tidak dipakai (tidak ada jenis bersatuan Kg).
  final double beratKg;

  /// Perkiraan volume (liter). 0 = tidak dipakai (tidak ada jenis bersatuan Lt).
  final double literL;
  final String desa;
  final String alamat;
  final String keterangan;

  /// data isian form b3 yang di oper ke konfirmasi screen biar sama
  const B3FormData({
    required this.idPeriode,
    required this.periodeLabel,
    required this.tanggalJemput,
    required this.jenis,
    required this.beratKg,
    required this.literL,
    required this.desa,
    required this.alamat,
    required this.keterangan,
  });

  /// format dobel ke string dmn kalo bulat ga pake koma, kalo desimal pake koma
  static String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toString().replaceAll('.', ',');

  /// join jenis b3 dan join perkiraan berat dan satuannya
  String get jenisText => jenis.join(', ');
  String get beratText => '${_fmt(beratKg)} kg';
  String get literText => '${_fmt(literL)} liter';

  /// "4 kg", "2 liter", "4 kg + 2 liter", atau teks info bila tidak ada perkiraan.
  String get estimasiText {
    final p = <String>[if (beratKg > 0) beratText, if (literL > 0) literText];
    return p.isEmpty ? 'Dicatat petugas saat penjemputan' : p.join(' + ');
  }
}

/// dikasih dari info screen . yang asalnya dari B3 WC 51-54 DAN B3 SERVICE 82, ID 51, DESA 54
class B3FormScreen extends StatefulWidget {
  final int idPeriode;
  final String periodeLabel;
  final String tanggalJemput;
  final List<String> desaOptions;
  final double beratMin;
  final double beratMax;
  final double literMin;
  final double literMax;
  const B3FormScreen({
    super.key,
    required this.idPeriode,
    required this.periodeLabel,
    required this.tanggalJemput,
    required this.desaOptions,
    required this.beratMin,
    required this.beratMax,
    required this.literMin,
    required this.literMax,
  });
  @override
  State<B3FormScreen> createState() => _B3FormScreenState();
}

class _B3FormScreenState extends State<B3FormScreen> {
  static const _green = AppColors.primary;
  static const _greenDark = AppColors.primaryDark;
  static const _cream = AppColors.pageBg;
  static const _field = AppColors.pageBg;
  static const _chipIdle = AppColors.cardBg;
  static const _banner = AppColors.cardBg;

  // Dimuat dari server (Jenis & Harga kategori B3 di web)
  List<_JenisB3> _jenisOptions = [];
  bool _jenisLoading = true;
  String? _jenisGagal;

  IconData _ikonJenis(String nama) {
    // jenis  jenis sampah b3
    final n = nama.toLowerCase();
    if (n.contains('bater') || n.contains('aki')) {
      return Icons.battery_charging_full_rounded;
    }
    if (n.contains('lampu')) {
      return Icons.lightbulb_outline_rounded;
    }
    if (n.contains('elektronik')) {
      return Icons.memory_rounded;
    }
    if (n.contains('obat')) {
      return Icons.medication_outlined;
    }
    if (n.contains('aerosol') || n.contains('cat')) {
      return Icons.format_paint_outlined;
    }
    return Icons.inventory_2_outlined;
  }

  /// MEMUAT JENIS DARI AAPI SERVICE 58 DAN B3WC 139, NAMA 141-142, KIRIM NAMA 147-148
  Future<void> _muatJenis() async {
    try {
      final list =
          await B3Service.getJenis(); // backend alur. api dipanggil  get jenis, api nembak get jenis sampah, baru warga controlleer nampilkan ke form
      if (!mounted) return;
      final opts = list.map((m) {
        final nama = (m['nama'] ?? '').toString();
        return _JenisB3(
          nama,
          _ikonJenis(nama),
          satuan: (m['satuan'] ?? '').toString(),
        );
      }).toList();
      setState(() {
        _jenisOptions = opts;
        _selectedJenis.removeWhere((j) => !opts.any((o) => o.label == j));

        /// kalo jenis dihapus dari server akan dibuang dari pilihan jenis
        _jenisLoading = false;
        _jenisGagal = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _jenisLoading = false;
        _jenisGagal = 'Gagal memuat jenis B3. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  /// Jenis yang sedang dipilih (objek lengkap dengan satuan).
  List<_JenisB3> get _terpilih =>
      _jenisOptions.where((o) => _selectedJenis.contains(o.label)).toList();

  List<String> get _desaOptions => widget.desaOptions;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _alamatCtrl;
  final _keteranganCtrl = TextEditingController();
  final _beratCtrl = TextEditingController();
  final _literCtrl = TextEditingController();

  bool get _perluKg => _terpilih.any((o) => o.ukur == 'kg');
  bool get _perluLiter => _terpilih.any((o) => o.ukur == 'liter');
  double get _minBerat => widget.beratMin;
  double get _maxBerat => widget.beratMax;
  double get _minLiter => widget.literMin;
  double get _maxLiter => widget.literMax;

  String _fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

  double _angka(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.').trim()) ?? 0;

  late final Set<String> _selectedJenis;
  bool _jenisError = false;
  String? _desa;
  bool _desaDariAkun = false;
  bool _lokasiLoading = false;

  Future<void> _muatDesaAkun() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final user =
          jsonDecode(prefs.getString('user_data') ?? '{}')
              as Map<String, dynamic>;
      final nama = (user['nama_desa'] ?? '').toString().trim();
      if (!mounted || nama.isEmpty) return;
      setState(() {
        _desa = nama;
        _desaDariAkun = true;
      });
    } catch (_) {
      // Sesi lama tanpa nama_desa: form memakai dropdown seperti sebelumnya.
    }
  }

  @override // alamat penjemputaan
  void initState() {
    super.initState();
    _alamatCtrl = TextEditingController();
    _selectedJenis = <String>{};
    _desa = null;
    _muatJenis();
    _muatDesaAkun();
  }

  @override
  void dispose() {
    _beratCtrl.dispose();
    _literCtrl.dispose();
    _alamatCtrl.dispose();
    _keteranganCtrl.dispose();
    super.dispose();
  }

  void _onLanjut() {
    FocusScope.of(context).unfocus();
    setState(
      () => _jenisError = _selectedJenis.isEmpty,
    ); // eror kalo belum di milih sampah  sebelum ke konfIr
    if (_selectedJenis.isEmpty || !_formKey.currentState!.validate())
      return; // sampah belum di isi

    final terpilih = _terpilih;
    final data = B3FormData(
      // objek konfir  di isi disini
      idPeriode: widget.idPeriode,
      periodeLabel: widget.periodeLabel.replaceFirst(
        RegExp(r'^Periode\s+'),
        '',
      ),
      tanggalJemput: widget.tanggalJemput,
      jenis: terpilih.map((o) => o.label).toList(),
      beratKg: _perluKg ? _angka(_beratCtrl) : 0,
      literL: _perluLiter ? _angka(_literCtrl) : 0,
      desa: _desa ?? '-',
      alamat: _alamatCtrl.text.trim(),
      keterangan: _keteranganCtrl.text.trim(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => B3KonfirmasiScreen(data: data)),
    );
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _periodeBanner(),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Jenis B3 *'),
                            _jenisChips(),
                            const SizedBox(height: 18),
                            _estimasiBagian(),
                            _label('Desa'),
                            _desaField(),
                            const SizedBox(height: 18),
                            _label('Alamat Penjemputan'),
                            _alamatField(),
                            const SizedBox(height: 18),
                            _label('Keterangan (Opsional)'),
                            _keteranganField(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _lanjutButton(),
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
                  Icons.warning_amber_rounded,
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
                      'Daftar Sampah B3',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Isi detail penjemputan sampah B3',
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

  Widget _periodeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _banner,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_note_rounded, size: 18, color: _greenDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.periodeLabel,
              style: const TextStyle(
                color: _greenDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: _greenDark,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _jenisChips() {
    if (_jenisLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    if (_jenisGagal != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _jenisGagal!,
              style: const TextStyle(color: Color(0xFFD32F2F), fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _jenisLoading = true;
                _jenisGagal = null;
              });
              _muatJenis();
            },
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (_jenisOptions.isEmpty) {
      return const Text(
        'Belum ada jenis B3 yang tersedia. Hubungi admin DLH.',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _jenisOptions.map((o) {
            final selected = _selectedJenis.contains(o.label);
            return GestureDetector(
              onTap: () => setState(() {
                selected
                    ? _selectedJenis.remove(o.label)
                    : _selectedJenis.add(o.label);
                _jenisError = false;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected ? _green : _chipIdle,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      o.icon,
                      size: 16,
                      color: selected ? Colors.white : _greenDark,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      o.satuan.isEmpty ? o.label : '${o.label} (${o.satuan})',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : _greenDark,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (_jenisError)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Pilih minimal satu jenis B3',
              style: TextStyle(color: Color(0xFFD32F2F), fontSize: 11.5),
            ),
          ),
      ],
    );
  }

  Widget _infoCatatan(String teks) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(
        Icons.info_outline_rounded,
        size: 15,
        color: Color(0xFF6B7A5E),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          teks,
          style: const TextStyle(color: Color(0xFF6B7A5E), fontSize: 11.5),
        ),
      ),
    ],
  );

  Widget _estimasiBagian() {
    if (_selectedJenis.isEmpty) return const SizedBox.shrink();

    final children = <Widget>[];
    if (_perluKg) {
      children
        ..add(_label('Perkiraan berat (kg) *'))
        ..add(_beratField())
        ..add(const SizedBox(height: 18));
    }
    if (_perluLiter) {
      children
        ..add(_label('Perkiraan volume (liter) *'))
        ..add(_literField())
        ..add(const SizedBox(height: 18));
    }
    children
      ..add(
        _infoCatatan(
          (_perluKg || _perluLiter)
              ? 'Perkiraan saja. Jumlah per jenis dicatat petugas saat penjemputan.'
              : 'Jumlah barang akan dicatat petugas saat penjemputan.',
        ),
      )
      ..add(const SizedBox(height: 18));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _beratField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _beratCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: _decoration(
            icon: Icons.scale_outlined,
            hint: 'Masukkan berat',
            suffix: _suffix('kg'),
          ),
          validator: (v) {
            if (!_perluKg) return null;
            final n = double.tryParse((v ?? '').replaceAll(',', '.').trim());
            if (n == null) return 'Isi perkiraan berat';
            if (n < _minBerat || n > _maxBerat) {
              return 'Berat harus antara ${_fmt(_minBerat)}–${_fmt(_maxBerat)} kg';
            }
            return null;
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            'Minimal ${_fmt(_minBerat)} kg, maksimal ${_fmt(_maxBerat)} kg per pendaftaran',
            style: const TextStyle(color: Color(0xFF6B7A5E), fontSize: 11),
          ),
        ),
      ],
    );
  }

    Widget _literField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _literCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: _decoration(
            icon: Icons.water_drop_outlined,
            hint: 'Masukkan volume',
            suffix: _suffix('liter'),
          ),
          validator: (v) {
            if (!_perluLiter) return null;
            final n = double.tryParse((v ?? '').replaceAll(',', '.').trim());
            if (n == null) return 'Isi perkiraan volume';
            if (n < _minLiter || n > _maxLiter) {
              return 'Volume harus antara ${_fmt(_minLiter)}–${_fmt(_maxLiter)} liter';
            }
            return null;
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            'Minimal ${_fmt(_minLiter)} liter, maksimal ${_fmt(_maxLiter)} liter per pendaftaran',
            style: const TextStyle(color: Color(0xFF6B7A5E), fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _suffix(String t) => Padding(
    padding: const EdgeInsets.only(right: 14),
    child: Text(
      t,
      style: const TextStyle(color: _greenDark, fontWeight: FontWeight.w600),
    ),
  );
  Widget _desaField() {
    // Desa diambil dari alamat registrasi akun dan dikunci.
    if (_desaDariAkun && _desa != null) {
      return TextFormField(
        key: ValueKey('desa-$_desa'),
        initialValue: _desa,
        readOnly: true,
        style: const TextStyle(
          color: _greenDark,
          fontSize: 13.5,
          fontFamily: 'Montserrat',
        ),
        decoration: _decoration(
          icon: Icons.location_city_outlined,
          hint: 'Desa',
        ),
      );
    }

    // Cadangan untuk sesi lama yang belum punya nama_desa.
    return DropdownButtonFormField<String>(
      key: ValueKey('desa-dd-$_desa'),
      initialValue: _desaOptions.contains(_desa) ? _desa : null,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _greenDark),
      decoration: _decoration(
        icon: Icons.location_city_outlined,
        hint: 'Pilih desa',
      ),
      style: const TextStyle(
        color: _greenDark,
        fontSize: 13.5,
        fontFamily: 'Montserrat',
      ),
      items: _desaOptions
          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
          .toList(),
      onChanged: (v) => setState(() => _desa = v),
      validator: (v) => v == null ? 'Pilih desa' : null,
    );
  }

  Widget _alamatField() {
    return TextFormField(
      controller: _alamatCtrl,
      textInputAction: TextInputAction.next,
      decoration: _decoration(
        icon: Icons.near_me_outlined,
        hint: 'Masukkan alamat lengkap',
        suffix: _lokasiLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : IconButton(
                tooltip: 'Gunakan lokasi saat ini',
                icon: const Icon(
                  Icons.my_location_rounded,
                  color: _greenDark,
                  size: 20,
                ),
                onPressed: _gunakanLokasi,
              ),
      ),
      validator: (v) {
        // validasi wajib isi alamat
        if ((v ?? '').trim().isEmpty) return 'Isi alamat penjemputan';
        if (v!.trim().length < 8) return 'Alamat terlalu singkat';
        return null;
      },
    );
  }

  Future<void> _gunakanLokasi() async {
    // fungsi awal mendapatkan alamat maps di browser
    if (_lokasiLoading) return;
    setState(() => _lokasiLoading = true);

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationMessage(
          kIsWeb
              ? 'Lokasi browser belum aktif. Izinkan akses lokasi di pengaturan browser.'
              : 'GPS belum aktif. Aktifkan lokasi perangkat, lalu coba lagi.',
          action: kIsWeb
              ? null
              : SnackBarAction(
                  label: 'Pengaturan',
                  onPressed: () async {
                    try {
                      await Geolocator.openLocationSettings();
                    } catch (e) {
                      debugPrint('Gagal membuka pengaturan lokasi: $e');
                    }
                  },
                ),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showLocationMessage(
          'Izin lokasi ditolak. Izinkan akses lokasi untuk melanjutkan.',
        );
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _showLocationMessage(
          kIsWeb
              ? 'Izin lokasi diblokir. Aktifkan akses lokasi melalui pengaturan browser.'
              : 'Izin lokasi diblokir. Aktifkan izin lokasi aplikasi melalui Pengaturan.',
          action: kIsWeb
              ? null
              : SnackBarAction(
                  label: 'Pengaturan',
                  onPressed: () async {
                    try {
                      await Geolocator.openAppSettings();
                    } catch (e) {
                      debugPrint('Gagal membuka pengaturan aplikasi: $e');
                    }
                  },
                ),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 20),
      );
      var alamat =
          '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
      var alamatDitemukan = false;

      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(const Duration(seconds: 10));
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final bagianAlamat =
              [
                    place.name,
                    place.street,
                    place.subLocality,
                    place.locality,
                    place.subAdministrativeArea,
                    place.administrativeArea,
                    place.postalCode,
                  ]
                  .where((bagian) => bagian != null && bagian.trim().isNotEmpty)
                  .toSet()
                  .join(', ');
          if (bagianAlamat.isNotEmpty) {
            alamat = bagianAlamat;
            alamatDitemukan = true;
          }
        }
      } on TimeoutException catch (e) {
        debugPrint('Reverse geocoding alamat penjemputan timeout: $e');
      } catch (e) {
        debugPrint('Gagal mengubah koordinat menjadi alamat: $e');
      }

      if (!mounted) return;
      setState(() => _alamatCtrl.text = alamat);
      if (!alamatDitemukan) {
        _showLocationMessage(
          'Alamat tidak ditemukan otomatis. Koordinat sudah diisi; silakan lengkapi alamat.',
        );
      }
    } on TimeoutException {
      _showLocationMessage(
        'Lokasi terlalu lama didapatkan. Coba lagi di area terbuka.',
      );
    } on LocationServiceDisabledException {
      _showLocationMessage(
        'GPS belum aktif. Aktifkan lokasi perangkat, lalu coba lagi.',
      );
    } on PermissionDeniedException {
      _showLocationMessage(
        'Izin lokasi ditolak. Izinkan akses lokasi untuk melanjutkan.',
      );
    } catch (e) {
      debugPrint('Gagal mendapatkan lokasi penjemputan B3: $e');
      _showLocationMessage(
        'Gagal mendapatkan lokasi. Periksa GPS dan izin lokasi.',
      );
    } finally {
      if (mounted) setState(() => _lokasiLoading = false);
    }
  }

  void _showLocationMessage(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Widget _keteranganField() {
    return TextFormField(
      controller: _keteranganCtrl,
      minLines: 3,
      maxLines: 5,
      maxLength: 200,
      textCapitalization: TextCapitalization.sentences,
      decoration: _decoration(
        hint: 'Jumlah, kondisi kemasan, patokan lokasi',
      ).copyWith(counterStyle: const TextStyle(fontSize: 11)),
    );
  }

  Widget _lanjutButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      color: _cream,
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _onLanjut,
          style: ElevatedButton.styleFrom(
            backgroundColor: _green,
            foregroundColor: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'Lanjut',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({
    IconData? icon,
    required String hint,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      filled: true,
      fillColor: _field,
      hintText: hint,
      hintStyle: TextStyle(
        color: _greenDark.withValues(alpha: 0.4),
        fontSize: 13,
      ),
      prefixIcon: icon == null
          ? null
          : Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE3EFD9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: _green),
              ),
            ),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(_green, 1.5),
      errorBorder: border(const Color(0xFFD32F2F)),
      focusedErrorBorder: border(const Color(0xFFD32F2F), 1.5),
    );
  }
}

class _JenisB3 {
  // agar data satu jenis B3 tersimpan rapi dalam satu objek
  final String label;
  final IconData icon;
  final String satuan;
  const _JenisB3(this.label, this.icon, {this.satuan = ''});

  /// 'kg' | 'liter' | 'lain' (Pcs dan sejenisnya: tanpa perkiraan)
  String get ukur {
    final s = satuan.toLowerCase().trim();
    if (const ['kg', 'kilogram', 'kilo'].contains(s)) return 'kg';
    if (const ['lt', 'l', 'liter', 'litre'].contains(s)) return 'liter';
    return 'lain';
  }
}
