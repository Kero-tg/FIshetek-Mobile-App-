import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

typedef SessionExpiredCallback = void Function();

/// Centralized HTTP client for the FiS7etk REST API (`/api/v1`).
///
/// Automatically injects Bearer access tokens, performs single-flight
/// refresh token rotation on HTTP 401 responses, and throws [ApiException]
/// parsed from the backend's unified `{ error: { code, message, details } }` envelope.
class ApiClient {
  final http.Client _httpClient;
  final TokenStorage tokenStorage;
  final String Function() _baseUrlProvider;
  SessionExpiredCallback? onSessionExpired;

  Completer<bool>? _refreshCompleter;

  ApiClient({
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String Function()? baseUrlProvider,
    this.onSessionExpired,
  })  : _httpClient = httpClient ?? http.Client(),
        tokenStorage = tokenStorage ?? SecureTokenStorage(),
        _baseUrlProvider = baseUrlProvider ?? (() => ApiConfig.baseUrl);

  String get baseUrl => _baseUrlProvider();

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _requestJson('GET', path, query: query, auth: auth);

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _requestJson('POST', path, body: body, query: query, auth: auth);

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _requestJson('PUT', path, body: body, query: query, auth: auth);

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _requestJson('PATCH', path, body: body, query: query, auth: auth);

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _requestJson('DELETE', path, body: body, query: query, auth: auth);

  Uri _buildUri(String path, Map<String, String>? query) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final raw = Uri.parse('$baseUrl$normalizedPath');
    if (query == null || query.isEmpty) {
      return raw;
    }
    final filtered = <String, String>{};
    for (final entry in query.entries) {
      if (entry.value.isNotEmpty) {
        filtered[entry.key] = entry.value;
      }
    }
    return raw.replace(queryParameters: {...raw.queryParameters, ...filtered});
  }

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool isRetry = false,
  }) async {
    final uri = _buildUri(path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
    };

    if (auth) {
      final tokens = await tokenStorage.readTokens();
      if (tokens != null && tokens.accessToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      }
    }

    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;
    try {
      response = await _sendHttp(method, uri, headers, encodedBody)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'TIMEOUT',
        message: 'Connection timed out. Please check your internet or backend server.',
      );
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Could not reach server ($baseUrl): $e',
      );
    }

    if (response.statusCode == 401 && auth && !isRetry) {
      final refreshed = await _refreshSessionSingleFlight();
      if (refreshed) {
        return _requestJson(
          method,
          path,
          body: body,
          query: query,
          auth: auth,
          isRetry: true,
        );
      }
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
    }

    final parsed = _decodeJsonMap(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return parsed;
    }

    throw ApiException.fromJson(response.statusCode, parsed);
  }

  Future<http.Response> _sendHttp(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? encodedBody,
  ) {
    switch (method) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: encodedBody);
      case 'PUT':
        return _httpClient.put(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers, body: encodedBody);
      default:
        throw UnsupportedError('HTTP method $method is not supported');
    }
  }

  Future<bool> _refreshSessionSingleFlight() async {
    final existing = _refreshCompleter;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<bool>();
    _refreshCompleter = completer;

    try {
      final current = await tokenStorage.readTokens();
      if (current == null || current.refreshToken.isEmpty) {
        completer.complete(false);
        return false;
      }

      final uri = _buildUri('/auth/refresh', null);
      final resp = await _httpClient
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode({'refresh_token': current.refreshToken}),
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final json = _decodeJsonMap(resp.body);
        final nextAccess = json['access_token']?.toString();
        final nextRefresh = json['refresh_token']?.toString();
        if (nextAccess != null &&
            nextAccess.isNotEmpty &&
            nextRefresh != null &&
            nextRefresh.isNotEmpty) {
          await tokenStorage.writeTokens(
            TokenPair(accessToken: nextAccess, refreshToken: nextRefresh),
          );
          completer.complete(true);
          return true;
        }
      }
      completer.complete(false);
      return false;
    } catch (_) {
      if (!completer.isCompleted) {
        completer.complete(false);
      }
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Map<String, dynamic> _decodeJsonMap(String body) {
    if (body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return {'data': decoded};
    } catch (_) {
      return const {};
    }
  }
}
