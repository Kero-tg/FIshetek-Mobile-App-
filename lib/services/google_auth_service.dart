import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'google_auth_button_stub.dart'
    if (dart.library.js_interop) 'google_auth_button_web.dart' as web_button;

/// Coordinates cross-platform Google Sign-In using `google_sign_in` 7.x.
class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  static const String defaultClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue:
        '645109733881-0l03o1ni1ae79dgh4fsb31tog3tuqbbh.apps.googleusercontent.com',
  );

  Future<void>? _initFuture;
  bool _initializedOk = false;

  bool get isSupportedPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  bool get supportsInteractiveAuthenticate =>
      GoogleSignIn.instance.supportsAuthenticate();

  Stream<GoogleSignInAuthenticationEvent> get authenticationEvents =>
      GoogleSignIn.instance.authenticationEvents;

  Future<void> ensureInitialized() {
    return _initFuture ??= _initializeInternal();
  }

  Future<void> _initializeInternal() async {
    if (!isSupportedPlatform) return;
    try {
      if (kIsWeb) {
        await GoogleSignIn.instance.initialize(clientId: defaultClientId);
      } else {
        await GoogleSignIn.instance.initialize(serverClientId: defaultClientId);
      }
      _initializedOk = true;
    } on MissingPluginException {
      // Headless widget tests without platform channels ignore Google Sign-In setup.
    } on UnimplementedError {
      // Unsupported desktop/test targets skip Google Sign-In initialization.
    }
  }

  /// Launches the native Google account chooser on Android/iOS and returns its ID token.
  Future<String?> authenticateAndGetIdToken() async {
    await ensureInitialized();
    if (!_initializedOk) {
      throw StateError(
        'Google Sign-In is not available on this platform.',
      );
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.trim().isEmpty) {
        throw StateError('Google Sign-In did not return an ID token.');
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
  }

  /// Builds the official GIS button on Web, or returns `null` elsewhere.
  Widget? buildWebSignInButton({required double width}) {
    if (!kIsWeb) return null;
    return web_button.buildGoogleWebButton(width: width);
  }

  Future<void> signOut() async {
    if (!_initializedOk) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore Google sign-out errors during app logout.
    }
  }
}
