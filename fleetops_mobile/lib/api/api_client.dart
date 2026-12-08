import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message, [this.status = 400]);
  final String message;
  final int status;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _token;

  void setToken(String? token) => _token = token;

  String? get token => _token;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/$'), '');
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Map<String, String> _headers() {
    final h = <String, String>{'Content-Type': 'application/json', 'Accept': 'application/json'};
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    return h;
  }

  Future<T> get<T>(String path, {Map<String, String>? query, T Function(dynamic)? parse}) async {
    final res = await _client.get(_uri(path, query), headers: _headers());
    return _decode(res, parse);
  }

  Future<T> post<T>(String path, {Object? body, T Function(dynamic)? parse}) async {
    final res = await _client.post(
      _uri(path),
      headers: _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(res, parse);
  }

  Future<T> patch<T>(String path, {Object? body, T Function(dynamic)? parse}) async {
    final res = await _client.patch(
      _uri(path),
      headers: _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(res, parse);
  }

  T _decode<T>(http.Response res, T Function(dynamic)? parse) {
    final dynamic data = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Request failed (${res.statusCode})';
      throw ApiException(msg, res.statusCode);
    }
    if (parse != null) return parse(data);
    return data as T;
  }
}
