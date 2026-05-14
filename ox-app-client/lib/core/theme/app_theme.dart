import 'package:flutter/material.dart';
import 'app_theme_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(AppThemeColors.light, Brightness.light);
  static ThemeData get dark => _build(AppThemeColors.dark, Brightness.dark);

  static ThemeData _build(AppThemeColors c, Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: c.bgBase,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.primaryBlue,
        onPrimary: Colors.white,
        secondary: c.emeraldAccent,
        onSecondary: Colors.white,
        surface: c.bgElevated,
        onSurface: c.textPrimary,
        error: c.errorRed,
        onError: Colors.white,
        outline: c.borderDefault,
        outlineVariant: c.borderEmphasis,
        onSurfaceVariant: c.textSecondary,
        primaryContainer: c.primaryDim,
        onPrimaryContainer: c.primaryBlue,
        secondaryContainer: c.emeraldDim,
        onSecondaryContainer: c.emeraldAccent,
        errorContainer: c.errorRed.withValues(alpha: 0.15),
        onErrorContainer: c.errorRed,
        surfaceContainerHighest: c.bgSubtle,
        surfaceContainerHigh: c.bgSurface,
        surfaceContainer: c.bgElevated,
        surfaceContainerLow: c.bgBase,
        surfaceContainerLowest: c.bgBase,
      ),
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgBase,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: IconThemeData(color: c.textPrimary),
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          fontFamily: 'Inter',
        ),
      ),
      cardTheme: CardThemeData(
        color: c.bgElevated,
        elevation: 0,
        shadowColor: c.cardShadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.borderDefault, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.borderDefault),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.borderDefault),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.primaryBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.errorRed),
        ),
        hintStyle: TextStyle(color: c.textMuted, fontFamily: 'Inter'),
        labelStyle: TextStyle(
          color: c.textSecondary,
          fontSize: 12,
          fontFamily: 'Inter',
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.borderDefault,
        thickness: 1,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.primaryBlue),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? Colors.white : c.textMuted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? c.primaryBlue : c.bgSubtle),
      ),
    );
  }
}
