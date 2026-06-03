import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../l10n/app_localizations.dart';

/// Altura aproximada da barra flutuante em [MainShell] (sem o inset do sistema).
/// Somar `MediaQuery.viewPaddingOf.bottom` em bottom sheets abertos dentro das tabs.
const double kMainShellBottomChrome = 88;

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int get _branchIndex => widget.navigationShell.currentIndex;

  void _onNavTap(BuildContext context, int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final bottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      // AgentHost foi movido para MaterialApp.builder em app.dart para garantir
      // que fica acima de qualquer dialog/bottomSheet do Navigator.
      // O RepaintBoundary de captura de prints (pageBoundaryKey) também vive lá,
      // envolvendo o Navigator raiz — assim a captura apanha a rota visível no
      // topo (ex.: Execução da Fase) e não só o conteúdo das tabs do shell.
      body: RepaintBoundary(
        child: Stack(
          children: [
            Positioned.fill(child: widget.navigationShell),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _FloatingNavBar(
                selectedIndex: _branchIndex,
                onTap: (i) => _onNavTap(context, i),
                homeLabel: t.navJobs,
                projectsLabel: t.navProjects,
                toolsLabel: t.navTools,
                profileLabel: t.navProfile,
                bottomPadding: bottom,
                isDarkTheme:
                    Theme.of(context).brightness == Brightness.dark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Floating Nav Bar ────────────────────────────────────────────────────────

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.selectedIndex,
    required this.onTap,
    required this.homeLabel,
    required this.projectsLabel,
    required this.toolsLabel,
    required this.profileLabel,
    required this.bottomPadding,
    required this.isDarkTheme,
  });

  final int selectedIndex;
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

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, bottomPadding + 12),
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
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _NavItem(
                  icon: LucideIcons.house,
                  label: homeLabel,
                  isSelected: selectedIndex == 0,
                  inactiveColor: navBarMuted,
                  onTap: () => onTap(0),
                ),
                _NavItem(
                  icon: LucideIcons.briefcase,
                  label: projectsLabel,
                  isSelected: selectedIndex == 1,
                  inactiveColor: navBarMuted,
                  onTap: () => onTap(1),
                ),
                _NavItem(
                  icon: LucideIcons.wrench,
                  label: toolsLabel,
                  isSelected: selectedIndex == 2,
                  inactiveColor: navBarMuted,
                  onTap: () => onTap(2),
                ),
                _NavItem(
                  icon: LucideIcons.circleUser,
                  label: profileLabel,
                  isSelected: selectedIndex == 3,
                  inactiveColor: navBarMuted,
                  onTap: () => onTap(3),
                ),
              ],
            ),
          ),
        ),
      ),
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
                style: const TextStyle(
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
