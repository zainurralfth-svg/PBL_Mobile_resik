import 'package:flutter_test/flutter_test.dart';
import 'package:resik/config/api_config.dart';

void main() {
  group('ApiConfig.imageUrl', () {
    test('rewrites a loopback URL to the app server origin', () {
      expect(
        ApiConfig.imageUrl('http://localhost:8000/uploads/artikel/foto.jpg'),
        '${ApiConfig.baseUrl}/media/artikel/foto.jpg',
      );
    });

    test('rewrites relative upload paths to the media endpoint', () {
      expect(
        ApiConfig.imageUrl('laporan/bukti.jpg'),
        '${ApiConfig.baseUrl}/media/laporan/bukti.jpg',
      );
    });

    test('encodes upload path segments', () {
      expect(
        ApiConfig.imageUrl('uploads/laporan/foto bukti.jpg'),
        '${ApiConfig.baseUrl}/media/laporan/foto%20bukti.jpg',
      );
    });

    test('keeps external image URLs unchanged', () {
      const url = 'https://images.example.com/artikel/foto.jpg';
      expect(ApiConfig.imageUrl(url), url);
    });
  });
}
