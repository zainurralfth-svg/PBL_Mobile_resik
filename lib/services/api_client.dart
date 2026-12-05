import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Pembungkus http yang otomatis menambahkan token login (Bearer) ke setiap permintaan.
class ApiClient {
  static const _tokenKey = 'auth_token';

  static Future<void> saveToken(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> clearToken() => saveToken(null);

  /// Header dasar + Authorization. Header tambahan dari pemanggil ikut digabung.
  static Future<Map<String, String>> headers([Map<String, String>? extra]) async {
    final token = await getToken();
    return {
      'Accept': 'application/json',
      ...?extra,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<http.Response> get(Uri url, {Map<String, String>? headers}) async =>
      http.get(url, headers: await ApiClient.headers(headers));

  static Future<http.Response> post(Uri url,
          {Map<String, String>? headers, Object? body, Encoding? encoding}) async =>
      http.post(url,
          headers: await ApiClient.headers(headers), body: body, encoding: encoding);

  static Future<http.Response> put(Uri url,
          {Map<String, String>? headers, Object? body, Encoding? encoding}) async =>
      http.put(url,
          headers: await ApiClient.headers(headers), body: body, encoding: encoding);

  static Future<http.Response> delete(Uri url,
          {Map<String, String>? headers, Object? body, Encoding? encoding}) async =>
      http.delete(url,
          headers: await ApiClient.headers(headers), body: body, encoding: encoding);

  /// Untuk permintaan multipart (unggah foto): panggil sebelum req.send().
  static Future<void> authorize(http.BaseRequest req) async {
    req.headers.addAll(await ApiClient.headers());
  }
}