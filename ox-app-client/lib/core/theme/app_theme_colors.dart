import 'package:flutter/material.dart';

/// Design-token color set registered as a Flutter ThemeExtension.
/// Two static instances — [light] and [dark] — are registered in AppTheme.
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.bgBase,
    required this.bgElevated,
    required this.bgSurface,
    required this.bgSubtle,
    required this.borderDefault,
    required this.borderEmphasis,
    required this.primaryBlue,
    required this.primaryMid,
    required this.primaryDim,
    required this.primaryGlow,
    required this.emeraldAccent,
    required this.emeraldDim,
    required this.emeraldGlow,
    required this.warningAmber,
    required this.errorRed,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
  });

  // ── Core tokens ─────────────────────────────────────────────────────────────
  final Color bgBase;
  final Color bgElevated;
  final Color bgSurface;
  final Color bgSubtle;
  final Color borderDefault;
  final Color borderEmphasis;

  final Color primaryBlue;
  final Color primaryMid;
  final Color primaryDim;
  final Color primaryGlow;

  final Color emeraldAccent;
  final Color emeraldDim;
  final Color emeraldGlow;

  final Color warningAmber;
  final Color errorRed;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // ── Legacy aliases (so old code compiles with minimal changes) ───────────────
  Color get appBackground => bgBase;
  Color get navBackground => bgElevated;
  Color get primary => primaryBlue;
  Color get primaryLight => primaryDim;
  Color get secondary => emeraldAccent;
  Color get accent => emeraldAccent;
  Color get accentLight => emeraldDim;
  Color get surface => bgElevated;
  Color get surfaceElevated => bgSurface;
  Color get surface2 => bgSubtle;
  Color get error => errorRed;
  Color get warning => warningAmber;
  Color get divider => borderDefault;
  Color get textDisabled => textMuted;
  Color get cardShadow => const Color(0x33000000);

  // ── Light theme ──────────────────────────────────────────────────────────────
  static const light = AppThemeColors(
    bgBase: Color(0xFFF5F7FA),
    bgElevated: Color(0xFFFFFFFF),
    bgSurface: Color(0xFFF0F2F5),
    bgSubtle: Color(0xFFE8EBF0),
    borderDefault: Color(0xFFD1D5DB),
    borderEmphasis: Color(0xFF9CA3AF),
    primaryBlue: Color(0xFF2563EB),
    primaryMid: Color(0xFF3B82F6),
    primaryDim: Color(0xFFDBEAFE),
    primaryGlow: Color(0x302563EB),
    emeraldAccent: Color(0xFF059669),
    emeraldDim: Color(0xFFD1FAE5),
    emeraldGlow: Color(0x28059669),
    warningAmber: Color(0xFFF59E0B),
    errorRed: Color(0xFFDC2626),
    textPrimary: Color(0xFF1F2937),
    textSecondary: Color(0xFF6B7280),
    textMuted: Color(0xFF9CA3AF),
  );

  // ── Dark theme ───────────────────────────────────────────────────────────────
  static const dark = AppThemeColors(
    bgBase: Color(0xFF0A0F1E),
    bgElevated: Color(0xFF111827),
    bgSurface: Color(0xFF1A2235),
    bgSubtle: Color(0xFF1E2A3E),
    borderDefault: Color(0xFF1E2D45),
    borderEmphasis: Color(0xFF2A3F5C),
    primaryBlue: Color(0xFF3D8EF0),
    primaryMid: Color(0xFF4B9BF5),
    primaryDim: Color(0xFF1A4A80),
    primaryGlow: Color(0x2E3D8EF0),
    emeraldAccent: Color(0xFF00D9A3),
    emeraldDim: Color(0xFF003D30),
    emeraldGlow: Color(0x2900D9A3),
    warningAmber: Color(0xFFF59E0B),
    errorRed: Color(0xFFF43F5E),
    textPrimary: Color(0xFFF1F5FF),
    textSecondary: Color(0xFF7E90A8),
    textMuted: Color(0xFF3B4F66),
  );

  // ── ThemeExtension implementation ────────────────────────────────────────────
  @override
  AppThemeColors copyWith({
    Color? bgBase,
    Color? bgElevated,
    Color? bgSurface,
    Color? bgSubtle,
    Color? borderDefault,
    Color? borderEmphasis,
    Color? primaryBlue,
    Color? primaryMid,
    Color? primaryDim,
    Color? primaryGlow,
    Color? emeraldAccent,
    Color? emeraldDim,
    Color? emeraldGlow,
    Color? warningAmber,
    Color? errorRed,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
  }) =>
      AppThemeColors(
        bgBase: bgBase ?? this.bgBase,
        bgElevated: bgElevated ?? this.bgElevated,
        bgSurface: bgSurface ?? this.bgSurface,
        bgSubtle: bgSubtle ?? this.bgSubtle,
        borderDefault: borderDefault ?? this.borderDefault,
        borderEmphasis: borderEmphasis ?? this.borderEmphasis,
        primaryBlue: primaryBlue ?? this.primaryBlue,
        primaryMid: primaryMid ?? this.primaryMid,
        primaryDim: primaryDim ?? this.primaryDim,
        primaryGlow: primaryGlow ?? this.primaryGlow,
        emeraldAccent: emeraldAccent ?? this.emeraldAccent,
        emeraldDim: emeraldDim ?? this.emeraldDim,
        emeraldGlow: emeraldGlow ?? this.emeraldGlow,
        warningAmber: warningAmber ?? this.warningAmber,
        errorRed: errorRed ?? this.errorRed,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
      );

  @override
  AppThemeColors lerp(AppThemeColors? other, double t) {
    if (other == null) return this;
    return AppThemeColors(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSubtle: Color.lerp(bgSubtle, other.bgSubtle, t)!,
      borderDefault: Color.lerp(borderDefault, other.borderDefault, t)!,
      borderEmphasis: Color.lerp(borderEmphasis, other.borderEmphasis, t)!,
      primaryBlue: Color.lerp(primaryBlue, other.primaryBlue, t)!,
      primaryMid: Color.lerp(primaryMid, other.primaryMid, t)!,
      primaryDim: Color.lerp(primaryDim, other.primaryDim, t)!,
      primaryGlow: Color.lerp(primaryGlow, other.primaryGlow, t)!,
      emeraldAccent: Color.lerp(emeraldAccent, other.emeraldAccent, t)!,
      emeraldDim: Color.lerp(emeraldDim, other.emeraldDim, t)!,
      emeraldGlow: Color.lerp(emeraldGlow, other.emeraldGlow, t)!,
      warningAmber: Color.lerp(warningAmber, other.warningAmber, t)!,
      errorRed: Color.lerp(errorRed, other.errorRed, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
    );
  }
}

/// Shorthand: `context.colors.bgBase`
extension AppColorsContext on BuildContext {
  AppThemeColors get colors =>
      Theme.of(this).extension<AppThemeColors>() ?? AppThemeColors.dark;
}
