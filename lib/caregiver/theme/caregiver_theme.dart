import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Caregiver color tokens mapped to the unified Phase 1 Vital Sanctuary palette.
class CareColors {
  static const primary = AppColors.primary;
  static const secondary = AppColors.secondary;
  static const background = AppColors.pale;
  static const mint = AppColors.mint;
  static const chip = Color(0xFFD6F0E6);
  static const ink = AppColors.dark;
  static const text = AppColors.text;
  static const gray = AppColors.textSecondary;
  static const border = AppColors.border;
  static const red = AppColors.red;
  static const redDark = Color(0xFFB91C1C);
  static const redBg = AppColors.criticalBg;
  static const amber = AppColors.orange;
  static const amberBg = Color(0xFFFEF3C7);
  static const disabled = AppColors.disabled;
}

TextStyle careText(double size,
        {FontWeight weight = FontWeight.w500,
        Color color = CareColors.ink,
        double? height}) =>
    TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height);

ThemeData buildCaregiverTheme() => appTheme();
