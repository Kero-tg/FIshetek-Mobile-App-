import 'package:flutter/widgets.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:google_sign_in_web/google_sign_in_web.dart' as web_gsi;

/// Renders Google's official Identity Services Sign-In button on Flutter Web.
Widget? buildGoogleWebButton({required double width}) {
  final platform = GoogleSignInPlatform.instance;
  if (platform is! web_gsi.GoogleSignInPlugin) {
    return null;
  }
  return platform.renderButton(
    configuration: web_gsi.GSIButtonConfiguration(
      type: web_gsi.GSIButtonType.standard,
      theme: web_gsi.GSIButtonTheme.outline,
      size: web_gsi.GSIButtonSize.large,
      text: web_gsi.GSIButtonText.continueWith,
      shape: web_gsi.GSIButtonShape.rectangular,
      logoAlignment: web_gsi.GSIButtonLogoAlignment.center,
      minimumWidth: width.clamp(200.0, 400.0).toDouble(),
    ),
  );
}
