import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_connection_policy.dart';

class ApiClient {
  static void Function()? onUnauthorized;
  static void Function()? onServerUnavailable;
  static bool _handlingUnauthorized = false;
  static bool _serverUnavailableNotified = false;

  static const _serverUnavailableMessage =
      'Server sedang tidak dapat dihubungi. Periksa koneksi internet atau hubungi Admin jR Futsal.';
  static const _requestTimeout = Duration(seconds: 15);
  static const _uploadTimeout = Duration(seconds: 45);

  static void resetUnauthorizedState() => _handlingUnauthorized = false;

  static Exception _reportServerUnavailable() {
    if (!_serverUnavailableNotified) {
      _serverUnavailableNotified = true;
      onServerUnavailable?.call();
    }
    return Exception(_serverUnavailableMessage);
  }

  static Exception _reportServerResponseError(int statusCode) => Exception(
        'Server membalas dengan error HTTP $statusCode. Coba lagi atau hubungi Admin jR Futsal.',
      );

  static void _markServerAvailable() => _serverUnavailableNotified = false;

  Future<T> _send<T>(
    Future<T> Function() operation, {
    Duration timeout = _requestTimeout,
    String method = 'GET',
  }) async {
    var attempt = 0;
    while (true) {
      try {
        final result = await operation().timeout(timeout);
        _markServerAvailable();
        return result;
      } catch (error) {
        if (ApiConnectionPolicy.shouldRetry(
          error,
          method: method,
          attempt: attempt,
        )) {
          attempt++;
          await Future<void>.delayed(const Duration(milliseconds: 350));
          continue;
        }
        if (ApiConnectionPolicy.isConnectionFailure(error)) {
          throw _reportServerUnavailable();
        }
        rethrow;
      }
    }
  }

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
    final response = await _send(
      () async {
        // Each retry needs a fresh MultipartRequest; send() finalizes the body.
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
          request.files.add(
            await http.MultipartFile.fromPath(fileField, filePath),
          );
        }
        final streamed = await request.send();
        return http.Response.fromStream(streamed);
      },
      timeout: _uploadTimeout,
      method: 'POST',
    );
    if (response.statusCode >= 500) {
      throw _reportServerResponseError(response.statusCode);
    }
    if (response.statusCode == 401 && token != null) {
      await _expireSession(preferences);
      throw Exception('Sesi login telah berakhir. Silakan masuk kembali.');
    }
    final decoded = _decodeJsonResponse(response, operation: 'Upload');
    if (response.statusCode >= 400 || decoded['success'] != true) {
      throw Exception(decoded['message'] ?? 'Upload gagal');
    }
    return decoded;
  }

  Future<List<int>> download(
    String endpoint, {
    Map<String, String>? query,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('token');
    final uri = endpointUri(endpoint).replace(queryParameters: query);
    final response = await _send(
      () => http.get(uri, headers: headers(token: token)),
      method: 'GET',
    );
    if (response.statusCode >= 500) {
      throw _reportServerResponseError(response.statusCode);
    }
    if (response.statusCode == 401 && token != null) {
      await _expireSession(preferences);
      throw Exception('Sesi login telah berakhir. Silakan masuk kembali.');
    }
    if (response.statusCode >= 400) {
      final error = _decodeJsonResponse(response, operation: 'Unduh berkas');
      throw Exception(error['message'] ?? 'Berkas gagal dimuat');
    }

    final contentType =
        response.headers['content-type']?.split(';').first.trim().toLowerCase();
    if (contentType != 'application/pdf' &&
        contentType != 'image/jpeg' &&
        contentType != 'image/png') {
      final error = _decodeJsonResponse(response, operation: 'Unduh berkas');
      throw Exception(error['message'] ?? 'Format berkas tidak didukung');
    }
    if (response.bodyBytes.isEmpty) {
      throw Exception('Berkas bukti pembayaran kosong.');
    }
    return response.bodyBytes;
  }

  Map<String, dynamic> _decodeJsonResponse(
    http.Response response, {
    required String operation,
  }) {
    final rawBody = response.body.trim();
    if (rawBody.isEmpty) {
      throw Exception(
          '$operation memberi response kosong (HTTP ${response.statusCode})');
    }
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException('Response bukan object JSON');
    } on FormatException {
      final preview =
          rawBody.length > 240 ? rawBody.substring(0, 240) : rawBody;
      throw Exception(
        '$operation gagal: server memberi response bukan JSON (HTTP ${response.statusCode}). $preview',
      );
    }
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
    response = await _send(() async {
      switch (method) {
        case 'POST':
          return http.post(
            uri,
            headers: requestHeaders,
            body: encodedBody,
          );
        case 'PUT':
          return http.put(
            uri,
            headers: requestHeaders,
            body: encodedBody,
          );
        default:
          return http.get(uri, headers: requestHeaders);
      }
    }, method: method);
    if (response.statusCode >= 500) {
      throw _reportServerResponseError(response.statusCode);
    }

    if (response.statusCode == 401 && token != null) {
      await _expireSession(preferences);
      throw Exception('Sesi login telah berakhir. Silakan masuk kembali.');
    }

    final decoded = _decodeJsonResponse(response, operation: 'Request API');

    if (response.statusCode >= 400 || decoded['success'] != true) {
      throw Exception(decoded['message'] ?? 'Request gagal');
    }
    return decoded;
  }
}
