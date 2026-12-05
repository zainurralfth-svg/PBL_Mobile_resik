import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../config/api_config.dart';
import 'b3_ditandai_dijemput_screen.dart';
import 'petugas_session.dart';
import 'package:resik/theme/app_colors.dart';

class B3DetailJemputScreen extends StatelessWidget {
  final Map<String, dynamic>? dataWarga;
  const B3DetailJemputScreen({super.key, this.dataWarga});

  Future<void> _tandaiTidakAda(BuildContext context) async {
    const hijau = AppColors.primaryDark;
    const opsi = {
      'rumah_kosong': 'Rumah kosong',
      'tidak_bisa_dihubungi': 'Warga tidak bisa dihubungi',
      'b3_belum_disiapkan': 'B3 belum disiapkan / tidak ada di lokasi',
      'lainnya': 'Lainnya',
    };
    String? alasan;
    String? error;
    Uint8List? foto;
    final catatanCtrl = TextEditingController();
    final picker = ImagePicker();

    Future<void> ambilFoto(ImageSource sumber, StateSetter setS) async {
      try {
        final file = await picker.pickImage(
          source: sumber,
          imageQuality: 70,
          maxWidth: 1280,
        );
        if (file == null) return;
        foto = await file.readAsBytes();
        setS(() => error = null);
      } catch (e) {
        debugPrint('Gagal mengambil foto bukti tidak ada di tempat: $e');
        setS(() => error = 'Foto tidak dapat diambil. Coba pilih foto lain.');
      }
    }

    void pilihFoto(StateSetter setS) {
      if (kIsWeb) {
        ambilFoto(ImageSource.gallery, setS);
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
                  ambilFoto(ImageSource.camera, setS);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari galeri'),
                onTap: () {
                  Navigator.pop(pickerContext);
                  ambilFoto(ImageSource.gallery, setS);
                },
              ),
            ],
          ),
        ),
      );
    }

    final hasil = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.pageBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tandai Tidak Ada di Tempat',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: hijau,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        height: 1.4,
                      ),
                      children: [
                        TextSpan(
                          text: 'Pilih alasan. Warga akan melihat status ',
                        ),
                        TextSpan(
                          text: 'Tidak ada di tempat',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextSpan(
                          text:
                              ' dan dapat mendaftar lagi di periode berikutnya.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...opsi.entries.map((e) {
                    final dipilih = alasan == e.key;
                    return GestureDetector(
                      onTap: () => setS(() {
                        alasan = e.key;
                        error = null;
                      }),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: dipilih ? AppColors.cardBg : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: dipilih ? hijau : AppColors.cardBg,
                            width: dipilih ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              dipilih
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              size: 20,
                              color: dipilih ? hijau : Colors.grey,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                e.value,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: dipilih
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: dipilih
                                      ? hijau
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  const Text(
                    'Foto Bukti (wajib)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => pilihFoto(setS),
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: error != null && foto == null
                              ? Colors.red
                              : AppColors.cardBg,
                        ),
                      ),
                      child: foto == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  color: hijau,
                                  size: 30,
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Ketuk untuk mengunggah foto',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                foto!,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                  ),
                  if (foto != null)
                    TextButton.icon(
                      onPressed: () => pilihFoto(setS),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Ganti foto'),
                    ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: catatanCtrl,
                    maxLength: 255,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: alasan == 'lainnya'
                          ? 'Catatan (wajib)'
                          : 'Catatan (opsional)',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBg),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: hijau, width: 1.5),
                      ),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: hijau,
                            side: const BorderSide(color: hijau),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () {
                            final catatan = catatanCtrl.text.trim();
                            if (alasan == null) {
                              setS(
                                () => error = 'Pilih alasan terlebih dahulu.',
                              );
                            } else if (alasan == 'lainnya' && catatan.isEmpty) {
                              setS(
                                () => error =
                                    'Catatan wajib diisi jika alasan "Lainnya".',
                              );
                            } else if (foto == null) {
                              setS(() => error = 'Foto bukti wajib diunggah.');
                            } else {
                              Navigator.pop(ctx, {
                                'alasan': alasan!,
                                'catatan': catatan,
                              });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD93025),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Konfirmasi',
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
        ),
      ),
    );

    if (hasil == null || !context.mounted) return;

    final idPetugas = await PetugasSession.getId();
    if (idPetugas == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi petugas tidak ditemukan, silakan login ulang.'),
        ),
      );
      return;
    }

    try {
      final request =
          http.MultipartRequest(
              'POST',
              Uri.parse(ApiConfig.petugasB3TaskTidakAda(dataWarga?['id'])),
            )
            ..headers['Accept'] = 'application/json'
            ..fields['id_petugas'] = idPetugas.toString()
            ..fields['alasan'] = hasil['alasan']!
            ..fields['catatan'] = hasil['catatan']!;
      request.files.add(
        http.MultipartFile.fromBytes(
          'foto',
          foto!,
          filename: 'bukti_tidak_ada.jpg',
        ),
      );
      final streamed = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final res = await http.Response.fromStream(streamed);
      if (!context.mounted) return;

      final decoded = jsonDecode(res.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Respons bukan objek JSON.');
      }
      final responseBody = decoded;
      if (res.statusCode == 200 && responseBody['success'] != false) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ditandai tidak ada di tempat.')),
        );
        Navigator.pop(context, 0.0); // non-null -> daftar warga refresh
      } else {
        final msg =
            (responseBody['message'] ?? 'Gagal menyimpan (${res.statusCode})')
                .toString();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } on FormatException catch (e) {
      debugPrint(
        'Respons server tidak valid saat menandai warga tidak ada: $e',
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Server mengirim respons yang tidak valid.'),
        ),
      );
    } catch (e) {
      debugPrint('Gagal mengirim status tidak ada di tempat: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String jenisB3 = 'Limbah B3';
    if (dataWarga?['items'] != null &&
        (dataWarga?['items'] as List).isNotEmpty) {
      jenisB3 = dataWarga?['items'].map((i) => i['jenis_b3']).join(', ');
    }

    final items = ((dataWarga?['items'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    String f(dynamic v) {
      final n = double.tryParse('$v') ?? 0;
      return n % 1 == 0
          ? n.toInt().toString()
          : n.toString().replaceAll('.', ',');
    }

    final jumlahText = items.isEmpty
        ? '-'
        : items
              .map((i) {
                final aktual = double.tryParse('${i['jumlah_petugas']}');
                final sat = (i['satuan'] ?? '').toString();
                return aktual != null
                    ? '${i['jenis_b3']} ${f(aktual)} $sat'.trim()
                    : '${i['jenis_b3']}';
              })
              .join('\n');
    final estKg = double.tryParse('${dataWarga?['est_berat']}') ?? 0;
    final estLt = double.tryParse('${dataWarga?['est_liter']}') ?? 0;
    final estimasiText = [
      if (estKg > 0) '${f(estKg)} kg',
      if (estLt > 0) '${f(estLt)} liter',
    ].join(' + ');
    final foto = ApiConfig.imageUrl(dataWarga?['foto_bukti']?.toString());
    final sudahDijemput = dataWarga?['status_db'] == 'menunggu_verifikasi';
    final bisaDijemput = dataWarga?['bisa_dijemput'] == true;
    final terkunci = !bisaDijemput || dataWarga?['status_db'] == 'diverifikasi';

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Detail Penjemputan',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: AppColors.cardBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dataWarga?['masyarakat']?['name'] ??
                                    'Warga RESIK',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dataWarga?['no_telepon']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Color(0xFFEEEEEE), thickness: 1),
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      icon: Icons.location_on_outlined,
                      title: 'Alamat',
                      value: dataWarga?['alamat']?.toString() ?? '-',
                    ),
                    _buildDetailRow(
                      icon: Icons.battery_charging_full_rounded,
                      title: 'Jenis B3',
                      value: jenisB3,
                    ),
                    _buildDetailRow(
                      icon: Icons.inventory_2_outlined,
                      title: 'Jumlah barang',
                      value: jumlahText,
                    ),
                    _buildDetailRow(
                      icon: Icons.scale_outlined,
                      title: 'Perkiraan',
                      value: estimasiText.isEmpty ? '-' : estimasiText,
                    ),
                    if (dataWarga?['berat_dijemput'] != null)
                      _buildDetailRow(
                        icon: Icons.scale,
                        title: 'Berat aktual',
                        value: '${dataWarga?['berat_dijemput']} kg',
                      ),

                    if (dataWarga?['status_db'] == 'tidak_ada_di_tempat')
                      _buildDetailRow(
                        icon: Icons.person_off_outlined,
                        title: 'Tidak ada di tempat',
                        value:
                            [
                                  dataWarga?['alasan_tidak_ada_label'],
                                  dataWarga?['catatan_tidak_ada'],
                                ]
                                .where(
                                  (e) =>
                                      e != null &&
                                      e.toString().trim().isNotEmpty,
                                )
                                .join('. '),
                      ),
                    _buildDetailRow(
                      icon: Icons.note_alt_outlined,
                      title: 'Keterangan',
                      value:
                          dataWarga?['catatan_verifikasi'] ??
                          'Tidak ada catatan',
                      isLast: foto.isEmpty,
                    ),
                    if (foto.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Foto bukti',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          foto,
                          width: double.infinity,
                          height: 180,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            height: 60,
                            child: Center(
                              child: Text(
                                'Foto tidak dapat dimuat',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.pageBg),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: terkunci
                          ? null
                          : () async {
                              final hasil = await Navigator.push<double>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => B3DitandaiDijemputScreen(
                                    idTask: dataWarga?['id'],
                                    nama:
                                        dataWarga?['masyarakat']?['name'] ??
                                        'Warga',
                                    estimasiKg:
                                        double.tryParse(
                                          (dataWarga?['berat_dijemput'] ??
                                                  dataWarga?['est_berat'])
                                              .toString(),
                                        ) ??
                                        0.0,
                                    items: items,
                                  ),
                                ),
                              );

                              if (hasil != null && context.mounted) {
                                Navigator.pop(context, hasil);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        disabledBackgroundColor: Colors.grey,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        !bisaDijemput
                            ? 'Bisa dijemput mulai ${dataWarga?['mulai_jemput'] ?? '-'}'
                            : sudahDijemput
                            ? 'Perbarui Data Penjemputan'
                            : 'Tandai Dijemput',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  if (bisaDijemput &&
                      const [
                        'terdaftar',
                        'dijadwalkan',
                        'tidak_ada_di_tempat',
                      ].contains(dataWarga?['status_db'])) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _tandaiTidakAda(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade700),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Tidak Ada di Tempat',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                if (!isLast)
                  const Divider(
                    color: Color(0xFFEEEEEE),
                    thickness: 1,
                    height: 1,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
