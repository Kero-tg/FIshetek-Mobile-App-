/// Structured exception matching the backend `{ error: { code, message, details } }` envelope.
class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final List<Map<String, dynamic>> details;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const [],
  });

  factory ApiException.fromJson(int statusCode, Map<String, dynamic>? json) {
    final err = json?['error'];
    if (err is Map<String, dynamic>) {
      final rawDetails = err['details'];
      final parsedDetails = rawDetails is List
          ? rawDetails
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];

      return ApiException(
        statusCode: statusCode,
        code: (err['code'] ?? 'API_ERROR').toString(),
        message: (err['message'] ?? 'Request failed ($statusCode)').toString(),
        details: parsedDetails,
      );
    }

    return ApiException(
      statusCode: statusCode,
      code: 'HTTP_$statusCode',
      message: 'Request failed with status $statusCode',
    );
  }

  bool get isConsentDenied => code == 'CONSENT_DENIED' || statusCode == 403;
  bool get isUnauthorized => code == 'UNAUTHORIZED' || statusCode == 401;
  bool get isNotFound => statusCode == 404;

  /// Human-readable summary including the first field validation issue when present.
  String get displayMessage {
    if (details.isNotEmpty) {
      final issue = details.first['issue']?.toString();
      if (issue != null && issue.isNotEmpty && issue != message) {
        return '$message: $issue';
      }
    }
    return message;
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $displayMessage';
}
