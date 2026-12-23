import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../data/app_state.dart';
import '../services/google_auth_service.dart';
import '../theme/app_theme.dart';
import 'api_feedback.dart';

/// Renders a platform-appropriate Google Sign-In control connected to `/auth/google`.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({
    super.key,
    this.disabled = false,
    this.hidden = false,
    this.onLoadingChanged,
  });

  final bool disabled;
  final bool hidden;
  final ValueChanged<bool>? onLoadingChanged;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  late final Future<void> _initFuture;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authSub;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _initFuture = GoogleAuthService.instance.ensureInitialized();
    _authSub = GoogleAuthService.instance.authenticationEvents.listen(
      _onAuthEvent,
      onError: _onAuthError,
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  bool get _isCurrentRoute =>
      mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  void _onAuthEvent(GoogleSignInAuthenticationEvent event) {
    if (!_isCurrentRoute) return;
    if (event is GoogleSignInAuthenticationEventSignIn) {
      unawaited(_submitIdToken(event.user.authentication.idToken));
    }
  }

  void _onAuthError(Object error) {
    if (!_isCurrentRoute) return;
    if (error is GoogleSignInException &&
        (error.code == GoogleSignInExceptionCode.canceled ||
            error.code == GoogleSignInExceptionCode.interrupted)) {
      return;
    }
    showErrorSnackBar(context, error);
  }

  Future<void> _submitIdToken(String? idToken) async {
    if (_submitting) return;
    if (idToken == null || idToken.trim().isEmpty) {
      if (mounted) {
        showErrorSnackBar(context, 'Google Sign-In did not return an ID token.');
      }
      return;
    }
    setState(() => _submitting = true);
    widget.onLoadingChanged?.call(true);
    try {
      final route = await AppState.instance.loginWithGoogleToken(idToken);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, route);
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        widget.onLoadingChanged?.call(false);
      }
    }
  }

  Future<void> _handleInteractivePress() async {
    if (_submitting || widget.disabled) return;
    setState(() => _submitting = true);
    widget.onLoadingChanged?.call(true);
    try {
      final idToken =
          await GoogleAuthService.instance.authenticateAndGetIdToken();
      if (idToken == null || !mounted) return;
      final route = await AppState.instance.loginWithGoogleToken(idToken);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, route);
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        widget.onLoadingChanged?.call(false);
      }
    }
  }

  Widget _buildNativeButton({required bool isDisabled, VoidCallback? onPressed}) {
    return OutlinedButton.icon(
      onPressed: isDisabled ? null : onPressed,
      icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
      label: Text(_submitting ? 'Signing in with Google...' : 'Continue with Google'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: Color(0xFFDCE5E2)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.disabled || _submitting;
    if (!kIsWeb) {
      return _buildNativeButton(
        isDisabled: isDisabled,
        onPressed: _handleInteractivePress,
      );
    }

    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (widget.hidden || !isCurrentRoute) {
      // Remove HtmlElementView from the DOM while dialogs/pushed routes are active
      // so pointer clicks never bleed through to the Google iframe.
      return const SizedBox(height: 48);
    }

    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildNativeButton(
            isDisabled: isDisabled,
            onPressed: () => showErrorSnackBar(context, snapshot.error!),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return _buildNativeButton(isDisabled: true, onPressed: null);
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth.clamp(200.0, 400.0).toDouble()
                : 360.0;
            final webButton =
                GoogleAuthService.instance.buildWebSignInButton(width: width);
            if (webButton == null) {
              return _buildNativeButton(isDisabled: true, onPressed: null);
            }
            return Center(
              child: SizedBox(
                width: width,
                height: 48,
                child: AbsorbPointer(
                  absorbing: isDisabled,
                  child: Opacity(
                    opacity: isDisabled ? 0.6 : 1.0,
                    child: webButton,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
