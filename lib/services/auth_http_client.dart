import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_client.dart';

/// Klien HTTP global: menambahkan "Authorization: Bearer <token>" ke setiap
/// permintaan menuju server RESIK. Dipasang sekali di main().
class AuthHttpClient extends http.BaseClient {
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.host == Uri.parse(ApiConfig.baseUrl).host) {
      final token = await ApiClient.getToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers.putIfAbsent('Accept', () => 'application/json');
    }
    return _inner.send(request);
  }
}