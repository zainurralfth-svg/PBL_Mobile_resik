import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../config/api_config.dart';
import 'petugas_session.dart';
import 'package:resik/theme/app_colors.dart';

/// Satu-satunya tempat logika "Tandai Tidak Ada di Tempat".
/// Dipanggil lewat [B3TidakAdaSheet.show]; hasil `true` = berhasil disimpan.
class B3TidakAdaSheet extends StatefulWidget {
  final dynamic idTask;
  final String nama;

  const B3TidakAdaSheet({super.key, required this.idTask, required this.nama});

  static Future<bool?> show(
    BuildContext context, {
    required dynamic idTask,
    required String nama,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => B3TidakAdaSheet(idTask: idTask, nama: nama),
    );
  }

  @override
  State<B3TidakAdaSheet> createState() => _B3TidakAdaSheetState();
}

class _B3TidakAdaSheetState extends State<B3TidakAdaSheet> {
  static const _hijau = AppColors.primaryDark;
  static const _oranye = AppColors.b3;

  // kode (dikirim ke server) -> label. Harus sama dengan B3Pendaftaran::ALASAN_TIDAK_ADA
  static const Map<String, String> _alasan = {
    'rumah_kosong': 'Rumah kosong',
    'tidak_bisa_dihubungi': 'Warga tidak bisa dihubungi',
    'b3_belum_disiapkan': 'B3 belum disiapkan / tidak ada di lokasi',
    'lainnya': 'Lainnya',
  };

  final _catatanCtrl = TextEditingController();
  final _picker = ImagePicker();
  String? _pilihan;
  Uint8List? _foto;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _catatanCtrl.dispose();
    super.dispose();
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
        _error = null;
      });
    } catch (e) {
      debugPrint('Gagal mengambil foto bukti tidak ada di tempat: $e');
      if (!mounted) return;
      setState(() => _error = 'Foto tidak dapat diambil. Coba pilih foto lain.');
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
      builder: (pickerContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dengan kamera'),
              onTap: () {
                Navigator.pop(pickerContext);
                _ambilFoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.pop(pickerContext);
                _ambilFoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _kirim() async {
    final catatan = _catatanCtrl.text.trim();

    if (_pilihan == null) {
      setState(() => _error = 'Pilih alasan terlebih dahulu.');
      return;
    }
    if (_pilihan == 'lainnya' && catatan.isEmpty) {
      setState(() => _error = 'Catatan wajib diisi jika alasannya "Lainnya".');
      return;
    }
    if (_foto == null) {
      setState(() => _error = 'Foto bukti wajib diunggah.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final idPetugas = await PetugasSession.getId();
      if (idPetugas == null) {
        throw Exception('Sesi petugas tidak ditemukan. Silakan login ulang.');
      }

      final req = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConfig.petugasB3TaskTidakAda(widget.idTask)),
      )
        ..headers['Accept'] = 'application/json'
        ..fields['id_petugas'] = idPetugas.toString()
        ..fields['alasan'] = _pilihan!
        ..fields['catatan'] = catatan;
      req.files.add(
        http.MultipartFile.fromBytes('foto', _foto!, filename: 'bukti_tidak_ada.jpg'),
      );

      final streamed = await req.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);

      Map<String, dynamic> body;
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw Exception(
          'Server mengirim respons tak terduga (kode ${response.statusCode}).',
        );
      }

      if (response.statusCode != 200 || body['success'] == false) {
        throw Exception(
          (body['message'] ?? 'Gagal menyimpan (kode ${response.statusCode}).')
              .toString(),
        );
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tandai Tidak Ada di Tempat',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _hijau,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Penjemputan B3 dari ${widget.nama} tidak dapat dilakukan. '
                'Warga akan melihat status "Tidak ada di tempat" beserta alasannya, '
                'dan dapat mendaftar lagi di periode berikutnya.',
                style: const TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
              ),
              const SizedBox(height: 12),
              ..._alasan.entries.map(
                (e) => RadioListTile<String>(
                  value: e.key,
                  groupValue: _pilihan,
                  onChanged: _loading
                      ? null
                      : (v) => setState(() {
                            _pilihan = v;
                            _error = null;
                          }),
                  title: Text(e.value, style: const TextStyle(fontSize: 13)),
                  activeColor: _hijau,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Foto Bukti (wajib)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _loading ? null : _pilihFoto,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _error != null && _foto == null
                          ? Colors.red
                          : AppColors.cardBg,
                    ),
                  ),
                  child: _foto == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined, color: _hijau, size: 30),
                            SizedBox(height: 6),
                            Text(
                              'Ketuk untuk mengunggah foto',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _foto!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              if (_foto != null)
                TextButton.icon(
                  onPressed: _loading ? null : _pilihFoto,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Ganti foto'),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _catatanCtrl,
                enabled: !_loading,
                maxLines: 3,
                maxLength: 255,
                decoration: InputDecoration(
                  labelText: _pilihan == 'lainnya'
                      ? 'Catatan (wajib)'
                      : 'Catatan (opsional)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 4),
                Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading ? null : () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loading ? null : _kirim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _oranye,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Simpan',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}