import 'package:flutter_test/flutter_test.dart';
import 'package:resik/features/b3/warga/b3_detail_screen.dart';

void main() {
  group('B3Detail.fromJson status parsing', () {
    test('maps completed pickups to the completed status', () {
      final detail = B3Detail.fromJson({
        'status': 'selesai',
        'tanggal_dijemput': '6 Des 2026',
      });

      expect(detail.status, B3DetailStatus.selesai);
      expect(detail.tanggalDijemput, '6 Des 2026');
    });

    test('maps missed pickups and preserves their date and reason', () {
      final detail = B3Detail.fromJson({
        'status': 'tidak_ada_di_tempat',
        'tanggal_tidak_ada': '6 Des 2026',
        'alasan': 'Rumah kosong',
      });

      expect(detail.status, B3DetailStatus.tidakAdaDiTempat);
      expect(detail.tanggalTidakAda, '6 Des 2026');
      expect(detail.alasan, 'Rumah kosong');
    });

    test('reads the assigned officer from nested or legacy API fields', () {
      final nested = B3Detail.fromJson({
        'status': 'dijadwalkan',
        'petugas': {'nama_lengkap': 'Budi Santoso'},
      });
      final legacy = B3Detail.fromJson({
        'status': 'dijadwalkan',
        'nama_petugas': 'Siti Aminah',
      });

      expect(nested.petugas, 'Budi Santoso');
      expect(legacy.petugas, 'Siti Aminah');
    });

    test('does not silently treat an unknown status as scheduled', () {
      expect(
        () => B3Detail.fromJson({'status': 'status_baru'}),
        throwsFormatException,
      );
    });
  });
}
