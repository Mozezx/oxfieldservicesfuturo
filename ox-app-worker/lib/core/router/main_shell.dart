import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../l10n/app_localizations.dart';

/// Altura aproximada da barra flutuante + FAB de câmera em [MainShell]
/// (sem o inset do sistema). Somar `MediaQuery.viewPaddingOf.bottom` em
/// bottom sheets abertos dentro das tabs do shell.
const double kMainShellBottomChrome = 104;

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  // Maps shell branch index (0–3) to visual nav index (0,1,3,4 — skipping 2=camera).
  int get _visualIndex {
    final b = navigationShell.currentIndex;
    return b >= 2 ? b + 1 : b;
  }

  void _onNavTap(BuildContext context, int visualIndex) {
    if (visualIndex == 2) {
      context.push('/camera');
      return;
    }
    final branch = visualIndex > 2 ? visualIndex - 1 : visualIndex;
    navigationShell.goBranch(
      branch,
      initialLocation: branch == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final bottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(child: navigationShell),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _FloatingNavBar(
              visualIndex: _visualIndex,
              onTap: (i) => _onNavTap(context, i),
              homeLabel: t.navJobs,
              projectsLabel: t.navProjects,
              toolsLabel: t.navTools,
              profileLabel: t.navProfile,
              bottomPadding: bottom,
              isDarkTheme: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Floating Nav Bar ────────────────────────────────────────────────────────

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.visualIndex,
    required this.onTap,
    required this.homeLabel,
    required this.projectsLabel,
    required this.toolsLabel,
    required this.profileLabel,
    required this.bottomPadding,
    required this.isDarkTheme,
  });

  final int visualIndex;
  final ValueChanged<int> onTap;
  final String homeLabel;
  final String projectsLabel;
  final String toolsLabel;
  final String profileLabel;
  final double bottomPadding;
  final bool isDarkTheme;

  @override
  Widget build(BuildContext context) {
    final navBarBg =
        isDarkTheme ? const Color(0xF2FFFFFF) : const Color(0xF2111117);
    final navBarMuted =
        isDarkTheme ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    final navOnLight = navBarBg.computeLuminance() > 0.5;
    final navBorderColor = navOnLight
        ? Colors.black.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.12);

    // Stack-based layout: FAB sits at top-center, nav bar has top padding so
    // the FAB overlaps it (28 px). No negative SizedBox — those break
    // BoxConstraints assertions in debug builds.
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        // Nav bar — top padding creates the visual gap below the FAB
        Padding(
          padding: EdgeInsets.fromLTRB(24, 28, 24, bottomPadding + 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                height: 64,
                decoration: BoxDecoration(
                  color: navBarBg,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: navBorderColor),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x50000000),
                      blurRadius: 32,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Left items (Home, Projects)
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _NavItem(
                            icon: LucideIcons.house,
                            label: homeLabel,
                            isSelected: visualIndex == 0,
                            inactiveColor: navBarMuted,
                            onTap: () => onTap(0),
                          ),
                          _NavItem(
                            icon: LucideIcons.briefcase,
                            label: projectsLabel,
                            isSelected: visualIndex == 1,
                            inactiveColor: navBarMuted,
                            onTap: () => onTap(1),
                          ),
                        ],
                      ),
                    ),
                    // Gap for camera FAB
                    const SizedBox(width: 56),
                    // Right items (Tools, Profile)
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _NavItem(
                            icon: LucideIcons.wrench,
                            label: toolsLabel,
                            isSelected: visualIndex == 3,
                            inactiveColor: navBarMuted,
                            onTap: () => onTap(3),
                          ),
                          _NavItem(
                            icon: LucideIcons.circleUser,
                            label: profileLabel,
                            isSelected: visualIndex == 4,
                            inactiveColor: navBarMuted,
                            onTap: () => onTap(4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Camera FAB — top-aligned, overlaps nav bar by 28 px
        _CameraFab(
          isActive: visualIndex == 2,
          onTap: () => onTap(2),
        ),
      ],
    );
  }
}

// ─── Nav Item ────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.inactiveColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const activeColor = AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 12 : 8,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? activeColor : inactiveColor,
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: activeColor,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Camera FAB ──────────────────────────────────────────────────────────────

class _CameraFab extends StatefulWidget {
  const _CameraFab({required this.isActive, required this.onTap});

  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_CameraFab> createState() => _CameraFabState();
}

class _CameraFabState extends State<_CameraFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = context.ox.scaffold;

    return GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Pulsing ring
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) {
                final scale = 1.0 + (_pulse.value * 0.35);
                final opacity = (1.0 - _pulse.value) * 0.5;
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: opacity),
                        width: 2,
                      ),
                    ),
                  ),
                );
              },
            ),
            // Main FAB button
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: bg, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.45),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                LucideIcons.camera,
                color: Colors.white,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
