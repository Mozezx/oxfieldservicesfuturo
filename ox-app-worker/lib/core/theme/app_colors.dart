import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary
  static const primary        = Color(0xFF0B242A);
  static const primaryDark    = Color(0xFF0B242A);
  /// Fundos “brand” legíveis com [textPrimary] (antes era igual a [primary] → texto sumia).
  static const primaryLight   = Color(0xFFE8F2F4);

  // Backgrounds
  static const appBackground  = Color(0xFFF8F8F8);
  static const navBackground  = Color(0xFFFFFFFF);
  static const surface        = Color(0xFFFFFFFF);
  static const surface2       = Color(0xFFF4F4F5);
  static const surface3       = Color(0xFFE4E4E7);

  // Text
  static const textPrimary    = Color(0xFF18181B);
  static const textSecondary  = Color(0xFF71717A);
  static const textTertiary   = Color(0xFFA1A1AA);
  static const textDisabled   = Color(0xFFD4D4D8);

  // Semantic
  static const success        = Color(0xFF22C55E);
  static const successLight   = Color(0xFFDCFCE7);
  static const warning        = Color(0xFF0B242A);
  static const warningLight   = Color(0xFF0B242A);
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
