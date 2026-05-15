import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary — bright teal (new design)
  static const primary        = Color(0xFF14B8C8);
  static const primaryDark    = Color(0xFF0B5C6B);
  static const primaryLight   = Color(0xFFE8F4F6);

  // Backgrounds (light mode)
  static const appBackground  = Color(0xFFF5F7FA);
  static const navBackground  = Color(0xFFFFFFFF);
  static const surface        = Color(0xFFFFFFFF);
  static const surface2       = Color(0xFFEEF2F6);
  static const surface3       = Color(0xFFE4E4E7);

  // Text
  static const textPrimary    = Color(0xFF111827);
  static const textSecondary  = Color(0xFF6B7280);
  static const textTertiary   = Color(0xFF9CA3AF);
  static const textDisabled   = Color(0xFFD1D5DB);

  // Semantic
  static const success        = Color(0xFF22C55E);
  static const successLight   = Color(0xFFDCFCE7);
  static const warning        = Color(0xFFF59E0B);
  static const warningLight   = Color(0xFFFEF3C7);
  static const error          = Color(0xFFEF4444);
  static const errorLight     = Color(0xFFFEF2F2);
  static const info           = Color(0xFF3B82F6);
  static const infoLight      = Color(0xFFEFF6FF);

  // Divider
  static const divider        = Color(0xFFE4E4E7);

  // Legacy aliases — kept to avoid breaking existing code
  static const secondary      = success;
  static const accent         = primary;
}
