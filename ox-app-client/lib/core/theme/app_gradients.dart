import 'package:flutter/material.dart';

class AppGradients {
  AppGradients._();

  // Background gradient for onboarding and login screens
  static const hero = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0A0F1E), Color(0xFF0D1828)],
  );

  // Primary CTA button gradient
  static const primaryButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4B9BF5), Color(0xFF3D8EF0)],
  );

  // Accent / emerald gradient (project cover placeholder)
  static const accent = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF00D9A3), Color(0xFF059669)],
  );

  // Surface card gradient
  static const surface = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A2235), Color(0xFF111827)],
  );

  // Dark overlay for images (full-bleed cards)
  static const overlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x22000000), Color(0xCC000000)],
    stops: [0.0, 0.3, 1.0],
  );
}
