import 'package:flutter_test/flutter_test.dart';
import 'package:resik/config/api_config.dart';

void main() {
  group('ApiConfig.imageUrl', () {
    test('rewrites a loopback URL to the app server origin', () {
      expect(
        ApiConfig.imageUrl(
          'http://localhost:8000/uploads/artikel/foto.jpg',
        ),
        'http://192.168.1.24:8000/uploads/artikel/foto.jpg',
      );
    });

    test('keeps external image URLs unchanged', () {
      const url = 'https://images.example.com/artikel/foto.jpg';
      expect(ApiConfig.imageUrl(url), url);
    });
  });
}
