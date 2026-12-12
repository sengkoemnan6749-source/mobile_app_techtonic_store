import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String code;
  final Map<String, dynamic>? payload;

  const ApiException(
    this.message, {
    this.statusCode = 0,
    this.code = 'API_ERROR',
    this.payload,
  });

  @override
  String toString() => message;
}

typedef TokenRefresher = Future<String?> Function();

class ApiClient {
  final http.Client _http;
  String baseUrl;
  String? authToken;
  String? user2faToken;
  TokenRefresher? onRefreshToken;

  ApiClient({
    http.Client? httpClient,
    String? baseUrl,
    this.authToken,
    this.user2faToken,
    this.onRefreshToken,
  })  : _http = httpClient ?? http.Client(),
        baseUrl = _normalizeBaseUrl(baseUrl ?? AppConfig.defaultApiBaseUrl);

  static String _normalizeBaseUrl(String raw) {
    var trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return AppConfig.defaultApiBaseUrl;
    return trimmed;
  }

  void setBaseUrl(String raw) {
    baseUrl = _normalizeBaseUrl(raw);
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final raw = path.startsWith('http') ? path : '$baseUrl$cleanPath';
    final uri = Uri.parse(raw);
    if (queryParameters == null || queryParameters.isEmpty) return uri;
    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        ...queryParameters,
      },
    );
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
    bool retried = false,
  }) {
    return _request(
      'GET',
      path,
      queryParameters: queryParameters,
      retried: retried,
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool retried = false,
  }) {
    return _request('POST', path, body: body ?? const {}, retried: retried);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool retried = false,
  }) {
    return _request('PUT', path, body: body ?? const {}, retried: retried);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool retried = false,
  }) {
    return _request('PATCH', path, body: body ?? const {}, retried: retried);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool retried = false,
  }) {
    return _request('DELETE', path, retried: retried);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    bool retried = false,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (authToken != null && authToken!.isNotEmpty)
        'Authorization': 'Bearer $authToken',
      if (user2faToken != null && user2faToken!.isNotEmpty)
        'x-user-2fa': user2faToken!,
    };

    http.Response response;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      final future = switch (method) {
        'GET' => _http.get(uri, headers: headers),
        'POST' => _http.post(uri, headers: headers, body: encoded),
        'PUT' => _http.put(uri, headers: headers, body: encoded),
        'PATCH' => _http.patch(uri, headers: headers, body: encoded),
        'DELETE' => _http.delete(uri, headers: headers),
        _ => _http.get(uri, headers: headers),
      };
      response = await future.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiException(
        'Server request timed out. Please try again.',
        statusCode: 408,
        code: 'REQUEST_TIMEOUT',
      );
    } catch (e) {
      throw ApiException(
        'Network error: $e',
        statusCode: 0,
        code: 'NETWORK_ERROR',
      );
    }

    Map<String, dynamic>? jsonPayload;
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          jsonPayload = decoded;
        }
      } catch (_) {
        jsonPayload = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final code = (jsonPayload?['code'] ?? 'API_ERROR').toString();
      if (response.statusCode == 401 &&
          !retried &&
          onRefreshToken != null &&
          (code == 'TOKEN_EXPIRED' || code == 'INVALID_TOKEN' || code == 'AUTH_REQUIRED')) {
        final refreshed = await onRefreshToken!.call();
        if (refreshed != null && refreshed.isNotEmpty) {
          authToken = refreshed;
          return _request(
            method,
            path,
            queryParameters: queryParameters,
            body: body,
            retried: true,
          );
        }
      }
      final errMessage = (jsonPayload?['error'] ??
              jsonPayload?['message'] ??
              'Request failed with status ${response.statusCode}')
          .toString();
      throw ApiException(
        errMessage,
        statusCode: response.statusCode,
        code: code,
        payload: jsonPayload,
      );
    }

    return jsonPayload ?? <String, dynamic>{'success': true};
  }
}
