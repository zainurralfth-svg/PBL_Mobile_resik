import 'package:flutter/material.dart';
import '../../../config/api_config.dart';
import 'b3_ditandai_dijemput_screen.dart';
import 'b3_tidak_ada_sheet.dart';
import 'package:resik/theme/app_colors.dart';

class B3DetailJemputScreen extends StatelessWidget {
  final Map<String, dynamic>? dataWarga;
  const B3DetailJemputScreen({super.key, this.dataWarga});

  List<Map<String, dynamic>> get _items => ((dataWarga?['items'] as List?) ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  static String _fmt(dynamic v) {
    final n = double.tryParse('$v') ?? 0;
    return n % 1 == 0 ? n.toInt().toString() : n.toString().replaceAll('.', ',');
  }

  Future<void> _tandaiTidakAda(BuildContext context) async {
    final ok = await B3TidakAdaSheet.show(
      context,
      idTask: dataWarga?['id'],
      nama: dataWarga?['masyarakat']?['name']?.toString() ?? 'Warga',
    );
    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ditandai tidak ada di tempat.')),
      );
      Navigator.pop(context, 0.0); // non-null -> daftar warga refresh
    }
  }

  Future<void> _tandaiDijemput(BuildContext context, List<Map<String, dynamic>> items) async {
    final hasil = await Navigator.push<double>(
      context,
      MaterialPageRoute(
        builder: (_) => B3DitandaiDijemputScreen(
          idTask: dataWarga?['id'],
          nama: dataWarga?['masyarakat']?['name']?.toString() ?? 'Warga',
          estimasiKg: double.tryParse(
                  '${dataWarga?['berat_dijemput'] ?? dataWarga?['est_berat']}') ??
              0.0,
          items: items,
        ),
      ),
    );
    if (hasil != null && context.mounted) Navigator.pop(context, hasil);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;

    final jenisB3 = items.isEmpty ? 'Limbah B3' : items.map((i) => i['jenis_b3']).join(', ');

    final jumlahText = items.isEmpty
        ? '-'
        : items.map((i) {
            final jml = double.tryParse('${i['jumlah_petugas']}') ??
                double.tryParse('${i['jumlah']}');
            final sat = (i['satuan'] ?? '').toString();
            return jml != null ? '${i['jenis_b3']} ${_fmt(jml)} $sat'.trim() : '${i['jenis_b3']}';
          }).join('\n');

    final estKg = double.tryParse('${dataWarga?['est_berat']}') ?? 0;
    final estLt = double.tryParse('${dataWarga?['est_liter']}') ?? 0;
    final estimasiText = [
      if (estKg > 0) '${_fmt(estKg)} kg',
      if (estLt > 0) '${_fmt(estLt)} liter',
    ].join(' + ');

    final foto = ApiConfig.imageUrl(dataWarga?['foto_bukti']?.toString());
    final statusDb = dataWarga?['status_db'];
    final sudahDijemput = statusDb == 'menunggu_verifikasi';
    final bisaDijemput = dataWarga?['bisa_dijemput'] == true;
    final terkunci = !bisaDijemput || statusDb == 'diverifikasi';
    final bisaTandaiTidakAda =
        bisaDijemput && const ['terdaftar', 'dijadwalkan', 'tidak_ada_di_tempat'].contains(statusDb);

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
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(20),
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
                          child: const Icon(Icons.person_outline_rounded,
                              color: AppColors.primaryDark),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dataWarga?['masyarakat']?['name'] ?? 'Warga RESIK',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dataWarga?['no_telepon']?.toString() ?? '-',
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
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
                    if (statusDb == 'tidak_ada_di_tempat')
                      _buildDetailRow(
                        icon: Icons.person_off_outlined,
                        title: 'Tidak ada di tempat',
                        value: [
                          dataWarga?['alasan_tidak_ada_label'],
                          dataWarga?['catatan_tidak_ada'],
                        ]
                            .where((e) => e != null && e.toString().trim().isNotEmpty)
                            .join('. '),
                      ),
                    _buildDetailRow(
                      icon: Icons.note_alt_outlined,
                      title: 'Keterangan',
                      value: dataWarga?['catatan_verifikasi']?.toString() ?? 'Tidak ada catatan',
                      isLast: foto.isEmpty,
                    ),
                    if (foto.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Foto bukti',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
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
                              child: Text('Foto tidak dapat dimuat',
                                  style: TextStyle(fontSize: 11, color: Colors.grey)),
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
                      onPressed: terkunci ? null : () => _tandaiDijemput(context, items),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        disabledBackgroundColor: Colors.grey,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        !bisaDijemput
                            ? 'Bisa dijemput mulai ${dataWarga?['mulai_jemput'] ?? '-'}'
                            : sudahDijemput
                                ? 'Perbarui Data Penjemputan'
                                : 'Tandai Dijemput',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ),
                  if (bisaTandaiTidakAda) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _tandaiTidakAda(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade700),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape:
                              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Tidak Ada di Tempat',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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
      padding: const EdgeInsets.only(bottom: 12),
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
                Text(title,
                    style: const TextStyle(
                        fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark)),
                const SizedBox(height: 8),
                if (!isLast)
                  const Divider(color: Color(0xFFEEEEEE), thickness: 1, height: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}