import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';
import 'b3_detail_jemput_screen.dart';
import 'petugas_session.dart';
import 'package:resik/theme/app_colors.dart';

class DaftarWargaDesaScreen extends StatefulWidget {
  final String namaDesa;
  final int? idDesa;
  const DaftarWargaDesaScreen({
    super.key,
    this.namaDesa = 'Desa Bagor',
    this.idDesa,
  });

  @override
  State<DaftarWargaDesaScreen> createState() => _DaftarWargaDesaScreenState();
}

class _DaftarWargaDesaScreenState extends State<DaftarWargaDesaScreen> {
  String _selectedFilter = 'Semua';
  List<dynamic> _wargaList = [];
  bool _isLoading = true;

  String get baseUrl => ApiConfig.baseUrl;

  @override
  void initState() {
    super.initState();
    _fetchWargaFromDatabase();
  }

  Future<void> _fetchWargaFromDatabase() async {
    try {
      final idPetugas = await PetugasSession.getId();
      var url = '$baseUrl/petugas/b3-tasks?id_petugas=$idPetugas';
      if (widget.idDesa != null) url += '&id_desa=${widget.idDesa}';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        setState(() {
          _wargaList = decoded['data'];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print("Error fetching data: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _selectedFilter == 'Semua'
        ? _wargaList
        : _wargaList.where((item) {
            String status = item['status'] ?? '';
            if (_selectedFilter == 'Belum' && status == 'pending') return true;
            if (_selectedFilter == 'Dijemput' && status == 'selesai') return true;
            if (_selectedFilter == 'Tidak ada' && status == 'tidak_ada') return true;
            return false;
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.namaDesa,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('Semua'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Belum'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Dijemput'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Tidak ada'),
                ],
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryDark))
                : _wargaList.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada data penjemputan di database.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: filteredList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _buildWargaCard(filteredList[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryDark : AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildWargaCard(Map<String, dynamic> item) {
  String statusDb = item['status'] ?? 'pending';
  String statusText = 'Dijadwalkan';
  Color statusBgColor = AppColors.tealLight;
  Color statusTextColor = const Color(0xFF045DBF);
   if (statusDb == 'selesai') {
    statusText = 'Selesai Dijemput';
    statusBgColor = AppColors.cardBg;
    statusTextColor = AppColors.primary;
   } else if (statusDb == 'tidak_ada') {
    statusText = 'Tidak Ada di Tempat';
    statusBgColor = AppColors.b3Bg;
    statusTextColor = AppColors.b3;
   }
    String jenisB3 = 'Limbah B3';
    if (item['items'] != null && (item['items'] as List).isNotEmpty) {
      jenisB3 = item['items'].map((i) => i['jenis_b3']).join(', ');
    }

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => B3DetailJemputScreen(dataWarga: item),
          ),
        );

        if (result != null && mounted) {
          _fetchWargaFromDatabase();
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['masyarakat']?['name'] ?? 'Warga RESIK',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['alamat']?.toString() ?? 'Alamat terdaftar di sistem',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusTextColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      jenisB3,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Est. ${item['est_berat'] ?? 0} kg',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}