import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../config/api_config.dart';
import 'petugas_session.dart';
import 'package:resik/theme/app_colors.dart';

class _C {
  static const green = AppColors.primary;
  static const cream = AppColors.pageBg;
  static const card = AppColors.pageBg;
  static const border = AppColors.cardBg;
  static const muted = AppColors.textSecondary;
}

class B3DitandaiDijemputScreen extends StatefulWidget {
  final dynamic idTask;
  final String nama;
  final double estimasiKg;

  /// Jenis barang terdaftar milik warga: [{id, jenis_b3, jumlah, jumlah_petugas}]
  final List<Map<String, dynamic>> items;

  const B3DitandaiDijemputScreen({
    super.key,
    required this.idTask,
    this.nama = 'Warga',
    this.estimasiKg = 4,
    this.items = const [],
  });

  @override
  State<B3DitandaiDijemputScreen> createState() => _B3DitandaiDijemputScreenState();
}

class _B3DitandaiDijemputScreenState extends State<B3DitandaiDijemputScreen> {
  /// Foto bukti wajib di aplikasi (di API tetap opsional supaya versi app lama tidak putus).
  static const bool _fotoWajib = true;

  final _catatan = TextEditingController();
  final _picker = ImagePicker();
  final _beratCtrl = TextEditingController();
  final _literCtrl = TextEditingController();
  Uint8List? _foto;
  String? _errorJumlah;
  String? _errorFoto;
  bool _isLoading = false;

  @override
  void dispose() {
    _catatan.dispose();
    _beratCtrl.dispose();
    _literCtrl.dispose();
    super.dispose();
  }

  void _snack(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    try {
      final f = await _picker.pickImage(source: sumber, imageQuality: 70, maxWidth: 1280);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      setState(() {
        _foto = bytes;
        _errorFoto = null;
      });
    } catch (e) {
      debugPrint('Gagal mengambil foto: $e');
      _snack('Kamera/galeri tidak bisa dibuka di perangkat ini.');
    }
  }

  void _pilihFoto() {
    // Web/desktop umumnya tidak punya kamera: langsung galeri.
    if (kIsWeb) {
      _ambilFoto(ImageSource.gallery);
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: _C.card,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: _C.green),
              title: const Text('Ambil dengan kamera'),
              onTap: () {
                Navigator.pop(context);
                _ambilFoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: _C.green),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.pop(context);
                _ambilFoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _simpanKeDatabase() async {
    // Berat (kg) dan volume (liter): angka >= 0, boleh desimal. Minimal salah satunya > 0.
    final beratTxt = _beratCtrl.text.trim().replaceAll(',', '.');
    final literTxt = _literCtrl.text.trim().replaceAll(',', '.');
    final berat = beratTxt.isEmpty ? 0.0 : double.tryParse(beratTxt);
    final liter = literTxt.isEmpty ? 0.0 : double.tryParse(literTxt);
    final salah = berat == null || liter == null || berat < 0 || liter < 0;
    final kosong = !salah && berat == 0 && liter == 0;
    final fotoKurang = _fotoWajib && _foto == null;

    setState(() {
      _errorJumlah = salah
          ? 'Isi berat/volume dengan angka 0 atau lebih.'
          : (kosong ? 'Isi berat (kg) atau volume (liter) aktual.' : null);
      _errorFoto = fotoKurang ? 'Foto bukti penjemputan wajib diisi.' : null;
    });
    if (salah || kosong || fotoKurang) return;

    final totalKg = berat!;
    final totalLt = liter!;

    final idPetugas = await PetugasSession.getId();
    if (idPetugas == null) {
      _snack('Sesi petugas tidak ditemukan. Silakan login ulang.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final req = http.MultipartRequest('POST', Uri.parse(ApiConfig.petugasB3TaskStatus(widget.idTask)))
        ..headers['Accept'] = 'application/json'
        ..fields['id_petugas'] = idPetugas.toString()
        ..fields['status'] = 'selesai'
        ..fields['catatan_verifikasi'] = _catatan.text
        ..fields['berat_dijemput'] = totalKg.toString()
        ..fields['liter_dijemput'] = totalLt.toString();

      if (_foto != null) {
        req.files.add(http.MultipartFile.fromBytes('foto', _foto!, filename: 'bukti.jpg'));
      }

      final streamed = await req.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        if (!mounted) return;
        _snack('Penjemputan berhasil disimpan.');
        Navigator.pop(context, totalKg);
        return;
      }

      var msg = 'Gagal menyimpan (${response.statusCode})';
      try {
        msg = (json.decode(response.body)['message'] ?? msg).toString();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack(msg);
    } catch (e) {
      debugPrint('Error updating: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Tidak dapat terhubung ke server.');
    }
  }

  InputDecoration _dekor({String? hint, String? error}) => InputDecoration(
        hintText: hint,
        errorText: error,
        filled: true,
        fillColor: _C.card,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _label(String t) => Text(t, style: const TextStyle(fontWeight: FontWeight.bold, color: _C.green));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      appBar: AppBar(
        backgroundColor: _C.green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Tandai Dijemput', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Warga: ${widget.nama}', style: const TextStyle(fontWeight: FontWeight.bold, color: _C.green)),
                    const SizedBox(height: 18),
                    if (widget.items.isNotEmpty) ...[
                      _label('Jenis terdaftar'),
                      const SizedBox(height: 6),
                      Text(
                        widget.items.map((e) => '${e['jenis_b3']}').join(', '),
                        style: const TextStyle(fontSize: 13, color: _C.muted),
                      ),
                      const SizedBox(height: 18),
                    ],
                    _label('Jumlah aktual'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _beratCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _dekor(hint: '0').copyWith(labelText: 'Berat', suffixText: 'kg'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _literCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _dekor(hint: '0').copyWith(labelText: 'Volume', suffixText: 'liter'),
                          ),
                        ),
                      ],
                    ),
                    if (_errorJumlah != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(_errorJumlah!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                    const SizedBox(height: 18),
                    _label(_fotoWajib ? 'Foto Bukti' : 'Foto Bukti (Opsional)'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _isLoading ? null : _pilihFoto,
                      child: Container(
                        height: 170,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: _C.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _errorFoto != null ? Colors.red : _C.border),
                        ),
                        child: _foto == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, color: _C.green, size: 32),
                                  SizedBox(height: 6),
                                  Text('Ketuk untuk menambah foto', style: TextStyle(fontSize: 12, color: _C.muted)),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(_foto!, fit: BoxFit.cover, width: double.infinity),
                              ),
                      ),
                    ),
                    if (_errorFoto != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(_errorFoto!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                    if (_foto != null)
                      TextButton.icon(
                        onPressed: _isLoading ? null : _pilihFoto,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Ganti foto'),
                      ),
                    const SizedBox(height: 18),
                    _label('Catatan (Opsional)'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _catatan,
                      maxLines: 3,
                      decoration: _dekor(hint: 'Kondisi kemasan, dll'),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _simpanKeDatabase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text('Simpan Penjemputan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}