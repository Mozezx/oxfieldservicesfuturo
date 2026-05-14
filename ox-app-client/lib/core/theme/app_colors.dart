import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Figma dark palette ──────────────────────────────────────────────────────
  static const bgBase         = Color(0xFF0A0F1E);
  static const bgElevated     = Color(0xFF111827);
  static const bgSurface      = Color(0xFF1A2235);
  static const bgSubtle       = Color(0xFF1E2A3E);
  static const borderDefault  = Color(0xFF1E2D45);
  static const borderEmphasis = Color(0xFF2A3F5C);

  static const primaryBlue    = Color(0xFF3D8EF0);
  static const primaryMid     = Color(0xFF4B9BF5);
  static const primaryDim     = Color(0xFF1A4A80);
  static const primaryGlow    = Color(0x2E3D8EF0); // ~18% opacity

  static const emeraldAccent  = Color(0xFF00D9A3);
  static const emeraldDim     = Color(0xFF003D30);
  static const emeraldGlow    = Color(0x2900D9A3);

  static const warningAmber   = Color(0xFFF59E0B);
  static const errorRed       = Color(0xFFF43F5E);

  static const textPrimary    = Color(0xFFF1F5FF);
  static const textSecondary  = Color(0xFF7E90A8);
  static const textMuted      = Color(0xFF3B4F66);

  // ── Legacy aliases (backwards compatibility) ────────────────────────────────
  static const appBackground   = bgBase;
  static const navBackground   = bgElevated;
  static const primary         = primaryBlue;
  static const primaryLight    = primaryDim;
  static const secondary       = emeraldAccent;
  static const accentLight     = emeraldDim;
  static const surface         = bgElevated;
  static const surfaceElevated = bgSurface;
  static const surface2        = bgSubtle;
  static const cardShadow      = Color(0x33000000);
  static const error           = errorRed;
  static const warning         = warningAmber;
  static const divider         = borderDefault;
  static const textDisabled    = textMuted;
  static const accent          = secondary;
}
