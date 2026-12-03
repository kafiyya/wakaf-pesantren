import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

/// Klien REST API. Semua rute dipanggil lewat index.php?r=rute.
class Api {
  static String? token;
  static void Function()? onUnauthorized;
  static const _timeout = Duration(seconds: 40);

  static Uri _uri(String route, [Map<String, dynamic>? params]) {
    final base = Uri.parse(apiBaseUrl);
    final qp = <String, String>{...base.queryParameters, 'r': route};
    params?.forEach((k, v) {
      if (v != null && '$v'.isNotEmpty) qp[k] = '$v';
    });
    return base.replace(queryParameters: qp);
  }

  static Map<String, String> _headers({bool json = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (json) h['Content-Type'] = 'application/json';
    if (token != null) {
      h['Authorization'] = 'Bearer $token';
      h['X-Auth-Token'] = token!;
    }
    return h;
  }

  static Future<dynamic> get(String route, [Map<String, dynamic>? params]) {
    return _send(() => http.get(_uri(route, params), headers: _headers()));
  }

  static Future<dynamic> post(String route, [Map<String, dynamic>? body]) {
    return _send(() => http.post(
          _uri(route),
          headers: _headers(json: true),
          body: jsonEncode(body ?? {}),
        ));
  }

  /// Kirim form-data beserta file. [files] berisi nama-field -> path file lokal.
  static Future<dynamic> multipart(
    String route,
    Map<String, dynamic> fields, {
    Map<String, String?> files = const {},
  }) {
    return _send(() async {
      final req = http.MultipartRequest('POST', _uri(route));
      req.headers.addAll(_headers());
      fields.forEach((k, v) {
        if (v == null) return;
        if (v is bool) {
          req.fields[k] = v ? '1' : '0';
        } else {
          req.fields[k] = '$v';
        }
      });
      for (final e in files.entries) {
        if (e.value != null && e.value!.isNotEmpty) {
          req.files.add(await http.MultipartFile.fromPath(e.key, e.value!));
        }
      }
      final streamed = await req.send().timeout(const Duration(seconds: 90));
      return http.Response.fromStream(streamed);
    });
  }

  static Future<dynamic> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(_timeout);
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } on HandshakeException {
      throw ApiException('Sertifikat SSL server bermasalah.');
    } on http.ClientException catch (e) {
      throw ApiException('Koneksi gagal: ${e.message}');
    }

    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw ApiException('Respons server tidak valid (HTTP ${res.statusCode}). Periksa alamat API di config.dart.', res.statusCode);
    }
    if (body is! Map || body['success'] != true) {
      final msg = body is Map ? (body['message'] ?? 'Terjadi kesalahan.') : 'Terjadi kesalahan.';
      if (res.statusCode == 401) onUnauthorized?.call();
      throw ApiException('$msg', res.statusCode);
    }
    return body['data'];
  }
}
