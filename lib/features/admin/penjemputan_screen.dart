import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:resik/features/b3/petugas/daftar_warga_desa_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import '../../config/api_config.dart';
import 'home_admin_screen.dart';
import 'package:resik/features/b3/petugas/b3_ringkasan_screen.dart'; // Import halaman ringkasan muatan
import 'package:resik/features/b3/petugas/petugas_session.dart';
import 'package:resik/theme/app_colors.dart';

class PenjemputanScreen extends StatefulWidget {
  final String? initialTab;
  const PenjemputanScreen({super.key, this.initialTab});

  @override
  State<PenjemputanScreen> createState() => _PenjemputanScreenState();
}

class _PenjemputanScreenState extends State<PenjemputanScreen> {
  String _activeBubble = 'rute_b3';

  // State Form Reguler
  final _formKey = GlobalKey<FormState>();
  final _waktuCtrl = TextEditingController();
  final _lokasiCtrl = TextEditingController();
  final _beratCtrl = TextEditingController();
  final _keteranganCtrl = TextEditingController();
  XFile? _imageFile;
  Uint8List? _imageBytes;
  final _picker = ImagePicker();
  bool _isFormLoading = false;
  Map<String, dynamic>? _adminData;
  bool get _bolehAjukan =>
      (_adminData?['level'] ?? '').toString().startsWith('bank_sampah_');

  // State Rute B3 (dari database)
  bool _b3Loading = true;
  String? _b3Error;
  String _b3Wilayah = '';
  String? _b3Jadwal;
  int _b3TotalWarga = 0;
  int _b3Dijemput = 0;
  double _b3TotalBerat = 0;
  double _b3TotalLiter = 0;
  List<Map<String, dynamic>> _b3ListDesa = [];

  @override
  void initState() {
    super.initState();
    _activeBubble = widget.initialTab ?? 'rute_b3';
    _loadAdminData();
    _fetchB3Rute();
  }

  // GET /petugas/b3-rute?id_petugas=..
  Future<void> _fetchB3Rute() async {
    if (mounted) {
      setState(() {
        _b3Loading = true;
        _b3Error = null;
      });
    }
    try {
      final idPetugas = await PetugasSession.getId();
      if (idPetugas == null) {
        throw 'Sesi petugas tidak ditemukan. Silakan login ulang.';
      }
      final res = await http
          .get(
            Uri.parse('${ApiConfig.petugasB3Rute}?id_petugas=$idPetugas'),
            headers: ApiConfig.headers,
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw 'Gagal memuat rute (${res.statusCode}).';
      }
      final data = jsonDecode(res.body)['data'];
      String? jadwal;
      final tgl = DateTime.tryParse('${data['jadwal_jemput'] ?? ''}');
      if (tgl != null) jadwal = DateFormat('dd/MM/yyyy').format(tgl);

      if (!mounted) return;
      setState(() {
        _b3Wilayah = (data['wilayah'] ?? '').toString();
        _b3Jadwal = jadwal;
        _b3TotalWarga = int.tryParse('${data['total_warga']}') ?? 0;
        _b3Dijemput = int.tryParse('${data['dijemput']}') ?? 0;
        _b3TotalBerat = double.tryParse('${data['total_berat']}') ?? 0;
        _b3TotalLiter = double.tryParse('${data['total_liter']}') ?? 0;
        _b3ListDesa = (data['list_desa'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _b3Loading = false;
      });
    } catch (e) {
      debugPrint('Error fetch rute B3: $e');
      if (!mounted) return;
      setState(() {
        _b3Error = e is String ? e : 'Tidak dapat terhubung ke server.';
        _b3Loading = false;
      });
    }
  }

  String _fmtAngka(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  String _fmtEstimasi(double kg, double liter) {
    final bagian = [
      if (kg > 0) '${_fmtAngka(kg)} kg',
      if (liter > 0) '${_fmtAngka(liter)} liter',
    ];
    return bagian.isEmpty ? '0 kg' : bagian.join(' + ');
  }

  @override
  void dispose() {
    _waktuCtrl.dispose();
    _lokasiCtrl.dispose();
    _beratCtrl.dispose();
    _keteranganCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataStr = prefs.getString('user_data');
    if (userDataStr != null && mounted) {
      final userData = jsonDecode(userDataStr);
      setState(() {
        _adminData = userData;
        _waktuCtrl.text = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
      });
    }
  }

  void _onBubbleTap(String bubble) {
    setState(() {
      _activeBubble = bubble;
    });
  }

  // --- LOGIKA FORM REGULER ---
  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1800,
      maxHeight: 1800,
      imageQuality: 85,
    );
    if (picked != null) {
      final imageBytes = await picked.readAsBytes();
      setState(() {
        _imageFile = picked;
        _imageBytes = imageBytes;
      });
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih Sumber Foto',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildImageSourceButton(
                        icon: Icons.camera_alt_rounded,
                        label: 'Kamera',
                        color: AppColors.primary,
                        onTap: () {
                          Navigator.pop(context);
                          _pickImage(ImageSource.camera);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildImageSourceButton(
                        icon: Icons.photo_library_rounded,
                        label: 'Galeri',
                        color: AppColors.teal,
                        onTap: () {
                          Navigator.pop(context);
                          _pickImage(ImageSource.gallery);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImageSourceButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isFormLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnackBar('Lokasi tidak aktif. Silakan aktifkan GPS.', Colors.red);
        setState(() => _isFormLoading = false);
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnackBar('Izin lokasi ditolak', Colors.red);
          setState(() => _isFormLoading = false);
          return;
        }
      }
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          Placemark place = placemarks[0];
          String alamat = [
            place.street,
            place.locality,
            place.administrativeArea,
            place.postalCode,
            place.country,
          ].where((e) => e != null && e.isNotEmpty).join(', ');
          setState(
            () => _lokasiCtrl.text = alamat.isEmpty
                ? '${position.latitude}, ${position.longitude}'
                : alamat,
          );
        } else {
          setState(
            () => _lokasiCtrl.text =
                '${position.latitude}, ${position.longitude}',
          );
        }
      } catch (e) {
        setState(
          () => _lokasiCtrl.text = '${position.latitude}, ${position.longitude}',
        );
      }
    } catch (e) {
      _showSnackBar('Gagal mendapatkan lokasi: $e', Colors.red);
    } finally {
      setState(() => _isFormLoading = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _submitPenjemputan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isFormLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final adminData = jsonDecode(prefs.getString('user_data') ?? '{}');
      final adminId = adminData['id_petugas'];
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/penjemputan/store'),
      );
      request.headers.addAll({'Accept': 'application/json'});
      request.fields['id_petugas'] = adminId.toString();
      request.fields['nama_admin'] =
      _adminData?['nama'] ?? _adminData?['nama_lengkap'] ?? 'Admin';
      request.fields['waktu'] = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      request.fields['lokasi'] = _lokasiCtrl.text;
      request.fields['berat'] = _beratCtrl.text.trim().replaceAll(',', '.');
      request.fields['keterangan'] = _keteranganCtrl.text;
      request.fields['status'] = 'diproses';
      if (_imageFile != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto',
            _imageBytes!,
            filename: 'penjemputan_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        );
      }
      var streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      var response = await http.Response.fromStream(streamedResponse);
      var result = jsonDecode(response.body);

      if (mounted) {
        setState(() => _isFormLoading = false);
        if (response.statusCode == 200 || response.statusCode == 201) {
          _showSnackBar('Penjemputan berhasil diajukan', AppColors.primary);
          _waktuCtrl.clear();
          _lokasiCtrl.clear();
          _beratCtrl.clear();
          _keteranganCtrl.clear();
          setState(() {
            _imageFile = null;
            _imageBytes = null;
          });
        } else {
          _showSnackBar(result['message'] ?? 'Gagal mengajukan penjemputan', Colors.red);
        }
      }
    } catch (e) {
      setState(() => _isFormLoading = false);
      _showSnackBar('Koneksi error: $e', Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.pageBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: AppColors.primary,
              size: 16,
            ),
          ),
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeAdminScreen()),
            (route) => false,
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Penjemputan Sampah',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // BUBBLE TABS (REGULER & RUTE B3)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            color: Colors.white,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildBubble(
                    'Reguler',
                    Icons.add_circle_outline_rounded,
                    _activeBubble == 'form',
                    () => _onBubbleTap('form'),
                  ),
                  const SizedBox(width: 12),
                  _buildBubble(
                    'Rute B3',
                    Icons.eco,
                    _activeBubble == 'rute_b3',
                    () => _onBubbleTap('rute_b3'),
                  ),
                ],
              ),
            ),
          ),
          // KONTEN SESUAI TAB YANG DIPILIH
          Expanded(
            child: _activeBubble == 'form'
                ? _buildKontenFormReguler()
                : _buildKontenRuteB3(),
          ),
        ],
      ),
    );
  }

  // --- KONTEN FORM REGULER ---
  Widget _buildKontenFormReguler() {
    if (_adminData != null && !_bolehAjukan) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'Pengajuan penjemputan hanya dapat dilakukan oleh petugas bank sampah desa.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14),
          ),
        ),
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Detail Penjemputan', 'Lengkapi data penjemputan'),
              const SizedBox(height: 16),
              _buildFotoUpload(),
              const SizedBox(height: 16),
              _buildWaktuField(),
              const SizedBox(height: 16),
              _buildLokasiField(),
              const SizedBox(height: 16),
              _buildBeratField(),
              const SizedBox(height: 16),
              _buildKeteranganField(),
              const SizedBox(height: 24),
              _buildSubmitButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.gradientStart, AppColors.gradientEnd],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFotoUpload() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Lokasi (Opsional)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _showImageSourceDialog,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _imageFile != null ? AppColors.primary : Colors.grey.shade200,
              ),
            ),
            child: _imageFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add_a_photo_rounded,
                          size: 32,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Upload Foto Lokasi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Format: JPG, PNG (Maks 10MB)',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildWaktuField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Waktu Pengajuan',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              const Icon(Icons.access_time_rounded, color: AppColors.primary, size: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _waktuCtrl.text.isEmpty ? 'Otomatis' : _waktuCtrl.text,
                  style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLokasiField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lokasi Penjemputan',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _isFormLoading ? null : _getCurrentLocation,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _lokasiCtrl.text.isEmpty
                        ? 'Klik untuk mendapatkan lokasi'
                        : _lokasiCtrl.text,
                    style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  ),
                ),
                const Icon(Icons.my_location_rounded, color: AppColors.primary, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBeratField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Estimasi Berat Sampah',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextFormField(
            controller: _beratCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: '0',
              prefixIcon: Icon(Icons.scale_rounded, color: AppColors.primary),
              suffixText: 'kg',
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Berat wajib diisi';
              final n = double.tryParse(v.trim().replaceAll(',', '.'));
              if (n == null) return 'Masukkan angka yang valid';
              if (n < 0.1) return 'Berat minimal 0,1 kg';
              if (n > 1000) return 'Berat maksimal 1000 kg';
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildKeteranganField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Keterangan (Opsional)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextFormField(
            controller: _keteranganCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Jenis sampah, akses lokasi, dll',
              prefixIcon: Icon(Icons.notes_rounded, color: AppColors.primary),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isFormLoading ? null : _submitPenjemputan,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isFormLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Kirim Pengajuan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }

  // --- KONTEN RUTE B3 (data dari database) ---
  Widget _buildKontenRuteB3() {
    if (_b3Loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_b3Error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_b3Error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _fetchB3Rute, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    final progress = _b3TotalWarga > 0 ? _b3Dijemput / _b3TotalWarga : 0.0;
    final judul = _b3Wilayah.startsWith('Kec.') ? 'Rute $_b3Wilayah' : 'Belum ada rute aktif';

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _fetchB3Rute,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                ),
                const SizedBox(height: 4),
                Text(
                  _b3Jadwal != null ? 'Jadwal penjemputan: $_b3Jadwal' : 'Periode berjalan',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Progres rute', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Text(
                      '$_b3Dijemput / $_b3TotalWarga warga',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.cardBg,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _buildB3StatCard('$_b3TotalWarga', 'Warga', AppColors.pageBg, AppColors.primary)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildB3StatCard(
                        _fmtEstimasi(_b3TotalBerat, _b3TotalLiter),
                        'Estimasi',
                        AppColors.tealLight,
                        AppColors.teal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _buildB3StatCard('$_b3Dijemput', 'Dijemput', const Color(0xFFFFF3E0), const Color(0xFFF57C00))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Desa dalam Rute',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                ),
                const SizedBox(height: 12),
                if (_b3ListDesa.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text('Belum ada desa pada rute ini.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                  )
                else
                  for (final desa in _b3ListDesa) _buildDesaB3Item(desa),
                const SizedBox(height: 16),
                // Tombol Ringkasan Muatan (desain P2) -> halaman P6
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const B3RingkasanScreen()),
                      ).then((_) => _fetchB3Rute());
                    },
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: const Text(
                      'Ringkasan Muatan',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildB3StatCard(String value, String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, color: textColor, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildDesaB3Item(Map<String, dynamic> desa) {
    final namaDesa = (desa['nama_desa'] ?? 'Desa').toString();
    final dijemput = desa['dijemput_desa'] ?? 0;
    final total = desa['total_warga_desa'] ?? 0;
    final estBerat = double.tryParse('${desa['est_berat_desa'] ?? 0}') ?? 0;
    final estLiter = double.tryParse('${desa['est_liter_desa'] ?? 0}') ?? 0;
    final status = (desa['status_rute'] ?? 'Dijadwalkan').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(namaDesa, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          '$dijemput / $total warga dijemput • est. ${_fmtEstimasi(estBerat, estLiter)}',
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(status, style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 14, color: AppColors.primary),
            ],
          ),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DaftarWargaDesaScreen(
                namaDesa: namaDesa,
                idDesa: int.tryParse('${desa['id_desa']}'),
              ),
            ),
          ).then((_) => _fetchB3Rute());
        },
      ),
    );
  }

  Widget _buildBubble(String label, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.cardBg,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ), 
          ],
        ),
      ),
    );
  }
}