import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  // Derleme komutuyla verilen adres (--dart-define=API_BASE_URL=...) .env'dekinden önceliklidir.
  // Böylece .env'yi değiştirmeden telefon (bilgisayarın Wi-Fi adresi) ve emülatör (10.0.2.2)
  // için farklı adreslerle derleme yapılabilir.
  static const _definedBaseUrl = String.fromEnvironment('API_BASE_URL');

  String get _baseUrl {
    final url = _definedBaseUrl.isNotEmpty
        ? _definedBaseUrl
        : dotenv.env['API_BASE_URL'];

    if (url == null || url.isEmpty) {
      throw Exception('API_BASE_URL .env dosyasında tanımlı değil.');
    }

    return url.replaceFirst(RegExp(r'/+$'), '');
  }

  Future<Map<String, String>> _headers() async {
    final session = Supabase.instance.client.auth.currentSession;
    final token = session?.accessToken;

    if (token == null) {
      throw Exception('Aktif oturum bulunamadı. Lütfen giriş yapın.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String path) async {
    final response = await _client
        .get(Uri.parse('$_baseUrl$path'), headers: await _headers())
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    final response = await _client
        .post(
          Uri.parse('$_baseUrl$path'),
          headers: await _headers(),
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(const Duration(seconds: 90));

    return _handleResponse(response);
  }

  Future<dynamic> put(String path, {required Map<String, dynamic> body}) async {
    final response = await _client
        .put(
          Uri.parse('$_baseUrl$path'),
          headers: await _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  Future<dynamic> delete(String path) async {
    final response = await _client
        .delete(Uri.parse('$_baseUrl$path'), headers: await _headers())
        .timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    final decoded = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode == 401) {
      unawaited(_signOutExpiredSession());
      throw ApiException(401, 'Oturum doğrulanamadı. Tekrar giriş yapın.');
    }

    throw ApiException(
      response.statusCode,
      decoded is Map
          ? decoded['detail']?.toString() ?? 'API hatası'
          : 'API hatası',
    );
  }

  Future<void> _signOutExpiredSession() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } on AssertionError {
      // A client may be used in a widget test before Supabase is initialized.
    }
  }

  void dispose() {
    _client.close();
  }
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}
