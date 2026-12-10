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

// Ini seperti membuat "formulir panel bawah" untuk menandai warga tidak ada.
// StatefulWidget karena isi formulir berubah-ubah (pilihan alasan, foto, catatan).
class B3TidakAdaSheet extends StatefulWidget {
  final dynamic idTask;
  final String nama;

  const B3TidakAdaSheet({super.key, required this.idTask, required this.nama});

  // Ini seperti "pintu" untuk membuka panel dari file lain.
  // Mengembalikan Future<bool?>: true = tersimpan, false = batal, null = ditutup.
  // isScrollControlled: true -> panel boleh tinggi saat keyboard muncul.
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

// Ini OTAK panel: menyimpan pilihan alasan, bytes foto, catatan, error, dan loading.
class _B3TidakAdaSheetState extends State<B3TidakAdaSheet> {
  static const _hijau = AppColors.primaryDark;
  static const _oranye = AppColors.b3;

  // Ini seperti "daftar menu" alasan yang tersedia.
  // Kode (dikirim ke server) dipisah dari label (ditampilkan ke user).
  // Harus sama dengan backend -> kontrak API.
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

  // Ini seperti "bersih-bersih saat pindah rumah".
  // Wajib hapus controller supaya tidak bocor memori (memory leak).
  @override
  void dispose() {
    _catatanCtrl.dispose();
    super.dispose();
  }

  // Ini seperti mengambil foto bukti dengan kamera/galeri.
  // Foto dikompres (kualitas 70%, lebar maks 1280) supaya upload ringan.
  // Kalau berhasil: simpan bytes ke state, hapus error.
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

  // Ini seperti menu pilihan "Kamera atau Galeri?".
  // Kalau di web -> langsung galeri (web tidak punya kamera).
  // Kalau di HP -> tampilkan bottom sheet dengan 2 pilihan.
  void _pilihFoto() {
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

  // Ini seperti "satpam" yang memeriksa formulir sebelum dikirim.
  // Tiga validasi: (1) alasan wajib dipilih, (2) kalau "Lainnya" catatan wajib,
  // (3) foto bukti wajib ada. Kalau gagal -> tampilkan error dan berhenti.
  // Kalau lolos -> cek sesi petugas, lalu kirim paket (foto + data) ke server.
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

      // Ini seperti mengirim paket berisi foto + data ke kantor pusat.
      // MultipartRequest = paket yang bisa berisi file + teks sekaligus.
      // Timeout 60 detik karena upload foto bisa lambat.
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

      // Ini seperti membaca balasan kantor pusat dengan aman.
      // Kalau server balas HTML (bukan JSON), beri pesan jelas, bukan crash.
      Map<String, dynamic> body;
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw Exception(
          'Server mengirim respons tak terduga (kode ${response.statusCode}).',
        );
      }

      // Ini seperti memeriksa balasan dengan "dua kunci":
      // cek status HTTP DAN flag success di body.
      // Karena beberapa API balas 200 tapi success: false.
      if (response.statusCode != 200 || body['success'] == false) {
        throw Exception(
          (body['message'] ?? 'Gagal menyimpan (kode ${response.statusCode}).')
              .toString(),
        );
      }

      // Sukses -> tutup panel, kembalikan true (sinyal "berhasil disimpan").
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      // Kalau error -> tampilkan DI DALAM panel (bukan snackbar),
      // supaya user bisa perbaiki tanpa menutup.
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ini seperti panel yang "naik" saat keyboard muncul.
    // Padding bawah = 16 + tinggi keyboard -> field tidak tertutup keyboard.
    // Sudut bulat hanya di atas + ada "handle" garis kecil di atas.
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
              // "Handle" kecil di atas panel (garis abu-abu).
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

              // Judul + deskripsi panel.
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

              // Ini seperti daftar pilihan radio (alasan).
              // "..." = spread: masukkan semua widget hasil map sekaligus.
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

              // Ini seperti area unggah foto bukti (wajib).
              // Kalau belum ada foto: tampilkan ikon + teks.
              // Kalau sudah ada: tampilkan gambarnya.
              // Border jadi merah kalau ada error dan foto belum diisi.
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
              // Tombol "Ganti foto" hanya muncul kalau sudah ada foto.
              if (_foto != null)
                TextButton.icon(
                  onPressed: _loading ? null : _pilihFoto,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Ganti foto'),
                ),
              const SizedBox(height: 8),

              // Ini seperti kolom catatan.
              // Label berubah jadi "wajib" kalau pilih "Lainnya".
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

              // Ini seperti pesan error yang muncul kalau ada masalah.
              if (_error != null) ...[
                const SizedBox(height: 4),
                Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ],
              const SizedBox(height: 12),

              // Ini seperti dua tombol di bawah: "Batal" dan "Simpan".
              // Batal -> tutup panel, kembalikan false.
              // Simpan -> panggil _kirim, berubah jadi spinner saat loading.
              // Keduanya disabled saat loading -> cegah double submit.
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