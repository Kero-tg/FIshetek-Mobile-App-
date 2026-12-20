import 'package:flutter/material.dart';

import '../services/api_exception.dart';

/// Extracts a concise user-facing error message from an [ApiException] or generic error.
String formatApiError(Object error) {
  if (error is ApiException) {
    return error.displayMessage;
  }
  return error.toString().replaceFirst('Exception: ', '');
}

void showErrorSnackBar(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(formatApiError(error)),
      backgroundColor: const Color(0xFFB3261E),
    ),
  );
}

void showSuccessSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
