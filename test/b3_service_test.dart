import 'package:flutter_test/flutter_test.dart';
import 'package:resik/services/B3_service.dart';

void main() {
  group('B3Service.userQueryParameters', () {
    test('supports a flat masyarakat session', () {
      expect(
        B3Service.userQueryParameters({
          'id_masyarakat': 12,
          'tipe': 'masyarakat',
        }),
        {'user_id': '12', 'tipe': 'masyarakat', 'id_masyarakat': '12'},
      );
    });

    test('supports a wrapped legacy login response', () {
      expect(
        B3Service.userQueryParameters({
          'data': {
            'tipe': 'pns',
            'user': {'id_pns': 34},
          },
        }),
        {'user_id': '34', 'tipe': 'pns', 'id_pns': '34'},
      );
    });

    test('rejects sessions without a usable account ID', () {
      expect(
        () => B3Service.userQueryParameters({'tipe': 'masyarakat'}),
        throwsException,
      );
    });
  });
}
