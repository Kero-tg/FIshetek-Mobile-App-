import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenPair {
  final String accessToken;
  final String refreshToken;

  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
  });
}

abstract class TokenStorage {
  Future<TokenPair?> readTokens();
  Future<void> writeTokens(TokenPair tokens);
  Future<void> clearTokens();
}

/// Pure in-memory token store useful for widget/unit tests.
class InMemoryTokenStorage implements TokenStorage {
  TokenPair? _tokens;

  @override
  Future<TokenPair?> readTokens() async => _tokens;

  @override
  Future<void> writeTokens(TokenPair tokens) async {
    _tokens = tokens;
  }

  @override
  Future<void> clearTokens() async {
    _tokens = null;
  }
}

/// Secure persistent storage backed by `FlutterSecureStorage`,
/// falling back cleanly to in-memory storage when platform channels are absent (e.g. widget tests).
class SecureTokenStorage implements TokenStorage {
  static const String _accessKey = 'fis7etk_access_token';
  static const String _refreshKey = 'fis7etk_refresh_token';

  final FlutterSecureStorage _storage;
  TokenPair? _memoryFallback;

  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<TokenPair?> readTokens() async {
    if (_memoryFallback != null) {
      return _memoryFallback;
    }
    try {
      final access = await _storage.read(key: _accessKey);
      final refresh = await _storage.read(key: _refreshKey);
      if (access != null &&
          access.isNotEmpty &&
          refresh != null &&
          refresh.isNotEmpty) {
        _memoryFallback = TokenPair(accessToken: access, refreshToken: refresh);
        return _memoryFallback;
      }
      return null;
    } on MissingPluginException {
      return _memoryFallback;
    } catch (_) {
      return _memoryFallback;
    }
  }

  @override
  Future<void> writeTokens(TokenPair tokens) async {
    _memoryFallback = tokens;
    try {
      await _storage.write(key: _accessKey, value: tokens.accessToken);
      await _storage.write(key: _refreshKey, value: tokens.refreshToken);
    } on MissingPluginException {
      // Headless widget tests without registered platform plugins use the memory cache.
    } catch (_) {
      // Keep memory cache active even if keystore access fails in restricted environments.
    }
  }

  @override
  Future<void> clearTokens() async {
    _memoryFallback = null;
    try {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } on MissingPluginException {
      // Ignore in test environments.
    } catch (_) {
      // Ignore storage deletion failures after memory clear.
    }
  }
}
