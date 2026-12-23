import 'package:flutter/foundation.dart';

/// Environment and platform-aware API configuration.
///
/// Override at build/run time using:
/// `flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1`
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _trimTrailingSlash(_envBaseUrl);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  /// Resolves a backend-relative `/api/v1/...` or `/...` URL against the active server origin.
  static String resolveUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    final uri = Uri.parse(baseUrl);
    final origin = '${uri.scheme}://${uri.authority}';
    final normalizedPath = pathOrUrl.startsWith('/') ? pathOrUrl : '/$pathOrUrl';
    return '$origin$normalizedPath';
  }

  static String _trimTrailingSlash(String url) {
    if (url.endsWith('/')) {
      return url.substring(0, url.length - 1);
    }
    return url;
  }
}
