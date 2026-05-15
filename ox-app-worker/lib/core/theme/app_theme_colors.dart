import 'package:flutter/material.dart';

/// Adaptive color tokens used by new widgets (nav bar, cards, etc.)
/// Access via [BuildContext.ox] extension.
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.scaffold,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.textStrong,
    required this.textMuted,
    required this.divider,
    required this.navBg,
    required this.navMuted,
  });

  final Color scaffold;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color textStrong;
  final Color textMuted;
  final Color divider;
  final Color navBg;
  final Color navMuted;

  static const light = AppThemeColors(
    scaffold: Color(0xFFF5F7FA),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEEF2F6),
    surface3: Color(0xFFE4E4E7),
    textStrong: Color(0xFF111827),
    textMuted: Color(0xFF6B7280),
    divider: Color(0x0F111827),
    navBg: Color(0xC7FFFFFF),
    navMuted: Color(0xFF9CA3AF),
  );

  static const dark = AppThemeColors(
    scaffold: Color(0xFF0A0F1E),
    surface: Color(0xFF111827),
    surface2: Color(0xFF1A2235),
    surface3: Color(0xFF1E2A3E),
    textStrong: Color(0xFFF3F4F6),
    textMuted: Color(0xFF9CA3AF),
    divider: Color(0x0FFFFFFF),
    navBg: Color(0xB81A2235),
    navMuted: Color(0xFF6B7280),
  );

  @override
  AppThemeColors copyWith({
    Color? scaffold,
    Color? surface,
    Color? surface2,
    Color? surface3,
    Color? textStrong,
    Color? textMuted,
    Color? divider,
    Color? navBg,
    Color? navMuted,
  }) =>
      AppThemeColors(
        scaffold: scaffold ?? this.scaffold,
        surface: surface ?? this.surface,
        surface2: surface2 ?? this.surface2,
        surface3: surface3 ?? this.surface3,
        textStrong: textStrong ?? this.textStrong,
        textMuted: textMuted ?? this.textMuted,
        divider: divider ?? this.divider,
        navBg: navBg ?? this.navBg,
        navMuted: navMuted ?? this.navMuted,
      );

  @override
  AppThemeColors lerp(AppThemeColors? other, double t) {
    if (other == null) return this;
    return AppThemeColors(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      surface3: Color.lerp(surface3, other.surface3, t)!,
      textStrong: Color.lerp(textStrong, other.textStrong, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navMuted: Color.lerp(navMuted, other.navMuted, t)!,
    );
  }
}

extension AppThemeColorsX on BuildContext {
  AppThemeColors get ox => Theme.of(this).extension<AppThemeColors>()!;
}
