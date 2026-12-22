import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../config/api_config.dart';
import '../../../services/b3_service.dart';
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

  /// Jenis barang terdaftar milik warga: [{id, jenis_b3, satuan, jumlah, jumlah_petugas}]
  final List<Map<String, dynamic>> items;

  const B3DitandaiDijemputScreen({
    super.key,
    required this.idTask,
    this.nama = 'Warga',
    this.estimasiKg = 4,
    this.items = const [],
  });

  @override
  State<B3DitandaiDijemputScreen> createState() =>
      _B3DitandaiDijemputScreenState();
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
  String? _errorSatuan;
  bool _isLoading = false;
  bool _memuatSatuan = false;
  late List<Map<String, dynamic>> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.items
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    if (_items.isNotEmpty && _items.any(_tanpaSatuan)) {
      _memuatSatuan = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _muatSatuanDariKatalog();
      });
    } else {
      _validasiSatuanItems();
    }
  }

  @override
  void dispose() {
    _catatan.dispose();
    _beratCtrl.dispose();
    _literCtrl.dispose();
    super.dispose();
  }

  // ===================== SATUAN YANG DIDAFTARKAN WARGA =====================

  /// 'kg' | 'liter' | 'lain' dari satuan item (aturannya sama dengan di server).
  String _ukur(String? satuan) {
    final s = (satuan ?? '').toLowerCase().trim();
    if (const ['kg', 'kilogram', 'kilo'].contains(s)) return 'kg';
    if (const ['lt', 'l', 'liter', 'litre'].contains(s)) return 'liter';
    return 'lain';
  }

  bool _tanpaSatuan(Map<String, dynamic> item) =>
      item['satuan']?.toString().trim().isNotEmpty != true;

  bool get _punyaKg =>
      _items.any((e) => _ukur(e['satuan']?.toString()) == 'kg');
  bool get _punyaLiter =>
      _items.any((e) => _ukur(e['satuan']?.toString()) == 'liter');

  /// Data lama / tanpa info satuan: pakai perilaku lama (dua kolom, salah satu cukup).
  bool get _modeLama => widget.items.isEmpty;

  /// Kolom yang ditampilkan: hanya sesuai satuan yang didaftarkan warga.
  bool get _tampilKg => _punyaKg || _modeLama;
  bool get _tampilLiter => _punyaLiter || _modeLama;

  void _validasiSatuanItems() {
    if (_items.any((item) => _ukur(item['satuan']?.toString()) == 'lain')) {
      _errorSatuan =
          'Satuan item belum dikenali. Periksa data jenis B3 lalu coba lagi.';
    }
  }

  Future<void> _muatSatuanDariKatalog() async {
    if (mounted) {
      setState(() {
        _memuatSatuan = true;
        _errorSatuan = null;
      });
    }

    try {
      final jenis = await B3Service.getJenis();
      final satuanByNama = <String, String>{
        for (final item in jenis)
          if ((item['nama'] ?? '').toString().trim().isNotEmpty)
            (item['nama'] ?? '').toString().trim().toLowerCase():
                (item['satuan'] ?? '').toString(),
      };
      final itemsDiperbarui = _items.map((item) {
        if (!_tanpaSatuan(item)) return item;
        final nama = (item['jenis_b3'] ?? '').toString().trim().toLowerCase();
        final satuan = satuanByNama[nama];
        return satuan == null ? item : {...item, 'satuan': satuan};
      }).toList();

      if (!mounted) return;
      setState(() {
        _items = itemsDiperbarui;
        _memuatSatuan = false;
        _errorSatuan =
            _items.any((item) => _ukur(item['satuan']?.toString()) == 'lain')
            ? 'Satuan item belum dikenali. Periksa data jenis B3 lalu coba lagi.'
            : null;
      });
    } catch (e) {
      debugPrint('Gagal memuat satuan jenis B3: $e');
      if (!mounted) return;
      setState(() {
        _memuatSatuan = false;
        _errorSatuan =
            'Satuan item gagal dimuat. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void _snack(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    try {
      final f = await _picker.pickImage(
        source: sumber,
        imageQuality: 70,
        maxWidth: 1280,
      );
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
              leading: const Icon(
                Icons.photo_library_outlined,
                color: _C.green,
              ),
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
    final beratTxt = _beratCtrl.text.trim().replaceAll(',', '.');
    final literTxt = _literCtrl.text.trim().replaceAll(',', '.');

    // Kolom yang tidak ditampilkan dianggap 0.
    final beratIn = !_tampilKg
        ? 0.0
        : (beratTxt.isEmpty ? 0.0 : double.tryParse(beratTxt));
    final literIn = !_tampilLiter
        ? 0.0
        : (literTxt.isEmpty ? 0.0 : double.tryParse(literTxt));

    String? errJumlah;
    if (beratIn == null || literIn == null || beratIn < 0 || literIn < 0) {
      errJumlah = 'Isi berat/volume dengan angka 0 atau lebih.';
    } else if (_modeLama) {
      // Data lama: cukup salah satu terisi.
      if (beratIn == 0 && literIn == 0) {
        errJumlah = 'Isi berat (kg) atau volume (liter) aktual.';
      }
    } else {
      // Satuan yang didaftarkan warga wajib diisi (> 0).
      final kurang = <String>[
        if (_punyaKg && beratIn <= 0) 'berat (kg)',
        if (_punyaLiter && literIn <= 0) 'volume (liter)',
      ];
      if (kurang.isNotEmpty) {
        errJumlah =
            'Isi ${kurang.join(' dan ')} aktual dengan angka lebih dari 0.';
      }
    }

    final fotoKurang = _fotoWajib && _foto == null;

    setState(() {
      _errorJumlah = errJumlah;
      _errorFoto = fotoKurang ? 'Foto bukti penjemputan wajib diisi.' : null;
    });
    if (errJumlah != null || fotoKurang) return;

    final totalKg = beratIn ?? 0.0;
    final totalLt = literIn ?? 0.0;

    final idPetugas = await PetugasSession.getId();
    if (idPetugas == null) {
      _snack('Sesi petugas tidak ditemukan. Silakan login ulang.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final req =
          http.MultipartRequest(
              'POST',
              Uri.parse(ApiConfig.petugasB3TaskStatus(widget.idTask)),
            )
            ..headers['Accept'] = 'application/json'
            ..fields['id_petugas'] = idPetugas.toString()
            ..fields['status'] = 'selesai'
            ..fields['catatan_verifikasi'] = _catatan.text
            ..fields['berat_dijemput'] = totalKg.toString()
            ..fields['liter_dijemput'] = totalLt.toString();

      if (_foto != null) {
        req.files.add(
          http.MultipartFile.fromBytes('foto', _foto!, filename: 'bukti.jpg'),
        );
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

  Widget _label(String t) => Text(
    t,
    style: const TextStyle(fontWeight: FontWeight.bold, color: _C.green),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      appBar: AppBar(
        backgroundColor: _C.green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Tandai Dijemput',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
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
                    Text(
                      'Warga: ${widget.nama}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _C.green,
                      ),
                    ),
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
                    if (_memuatSatuan)
                      const LinearProgressIndicator()
                    else if (_errorSatuan != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _errorSatuan!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                          TextButton(
                            onPressed: _muatSatuanDariKatalog,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          if (_tampilKg)
                            Expanded(
                              child: TextField(
                                controller: _beratCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _dekor(hint: '0').copyWith(
                                  labelText: _modeLama ? 'Berat' : 'Berat *',
                                  suffixText: 'kg',
                                ),
                              ),
                            ),
                          if (_tampilKg && _tampilLiter)
                            const SizedBox(width: 12),
                          if (_tampilLiter)
                            Expanded(
                              child: TextField(
                                controller: _literCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _dekor(hint: '0').copyWith(
                                  labelText: _modeLama ? 'Volume' : 'Volume *',
                                  suffixText: 'liter',
                                ),
                              ),
                            ),
                        ],
                      ),
                    if (_errorJumlah != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          _errorJumlah!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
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
                          border: Border.all(
                            color: _errorFoto != null ? Colors.red : _C.border,
                          ),
                        ),
                        child: _foto == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: _C.green,
                                    size: 32,
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Ketuk untuk menambah foto',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _C.muted,
                                    ),
                                  ),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  _foto!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                      ),
                    ),
                    if (_errorFoto != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          _errorFoto!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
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
                  onPressed: _isLoading || _memuatSatuan || _errorSatuan != null
                      ? null
                      : _simpanKeDatabase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Simpan Penjemputan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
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
}
