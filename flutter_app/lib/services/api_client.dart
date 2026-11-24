import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static void Function()? onUnauthorized;
  static bool _handlingUnauthorized = false;

  static void resetUnauthorizedState() => _handlingUnauthorized = false;

  Future<void> _expireSession(SharedPreferences preferences) async {
    await preferences.clear();
    if (_handlingUnauthorized) return;
    _handlingUnauthorized = true;
    onUnauthorized?.call();
  }

  // URL harus diberikan per lingkungan agar build production tidak memakai
  // alamat server development secara tidak sengaja.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static Map<String, String> headers({String? token, bool json = false}) => {
        'ngrok-skip-browser-warning': 'true',
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Uri endpointUri(String endpoint) {
    if (baseUrl.trim().isEmpty) {
      throw StateError(
        'URL API belum diatur. Jalankan build dengan --dart-define=API_BASE_URL=https://domain-anda/api.',
      );
    }
    return Uri.parse('$baseUrl/${endpoint.replaceFirst(RegExp(r'^/+'), '')}');
  }

  Future<Map<String, dynamic>> upload(
    String endpoint, {
    required Map<String, String> fields,
    String? filePath,
    List<int>? fileBytes,
    String? fileName,
    String fileField = 'bukti',
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('token');
    final uri = endpointUri(endpoint);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(headers(token: token));
    request.fields.addAll(fields);
    if (fileBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        fileField,
        fileBytes,
        filename: fileName ?? 'upload',
      ));
    } else if (filePath != null) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 401 && token != null) {
      await _expireSession(preferences);
      throw Exception('Sesi login telah berakhir. Silakan masuk kembali.');
    }
    final rawBody = response.body.trim();
    if (rawBody.isEmpty) {
      throw Exception('Response upload kosong (HTTP ${response.statusCode})');
    }
    final decoded = jsonDecode(rawBody) as Map<String, dynamic>;
    if (response.statusCode >= 400 || decoded['success'] != true) {
      throw Exception(decoded['message'] ?? 'Upload gagal');
    }
    return decoded;
  }

  Future<Map<String, dynamic>> request(
    String endpoint, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('token');
    final uri = endpointUri(endpoint).replace(queryParameters: query);
    final requestHeaders = headers(token: token, json: true);

    late http.Response response;
    final encodedBody = body == null ? null : jsonEncode(body);
    switch (method) {
      case 'POST':
        response = await http.post(
          uri,
          headers: requestHeaders,
          body: encodedBody,
        );
        break;
      case 'PUT':
        response = await http.put(
          uri,
          headers: requestHeaders,
          body: encodedBody,
        );
        break;
      default:
        response = await http.get(uri, headers: requestHeaders);
    }

    if (response.statusCode == 401 && token != null) {
      await _expireSession(preferences);
      throw Exception('Sesi login telah berakhir. Silakan masuk kembali.');
    }

    final rawBody = response.body.trim();
    if (rawBody.isEmpty) {
      throw Exception(
        'Response API kosong (HTTP ${response.statusCode}). Periksa URL API dan error PHP.',
      );
    }

    Map<String, dynamic> decoded;
    try {
      final json = jsonDecode(rawBody);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Response bukan object JSON');
      }
      decoded = json;
    } on FormatException {
      final preview =
          rawBody.length > 300 ? rawBody.substring(0, 300) : rawBody;
      throw Exception(
        'Response API bukan JSON (HTTP ${response.statusCode}): $preview',
      );
    }

    if (response.statusCode >= 400 || decoded['success'] != true) {
      throw Exception(decoded['message'] ?? 'Request gagal');
    }
    return decoded;
  }
}
