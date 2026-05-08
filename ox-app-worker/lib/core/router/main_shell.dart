import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';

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

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: _OxBottomNav(
        visualIndex: _visualIndex,
        onTap: (i) => _onNavTap(context, i),
        homeLabel: t.navJobs,
        projectsLabel: t.navProjects,
        toolsLabel: t.navTools,
        profileLabel: t.navProfile,
      ),
    );
  }
}

class _OxBottomNav extends StatelessWidget {
  const _OxBottomNav({
    required this.visualIndex,
    required this.onTap,
    required this.homeLabel,
    required this.projectsLabel,
    required this.toolsLabel,
    required this.profileLabel,
  });

  final int visualIndex;
  final ValueChanged<int> onTap;
  final String homeLabel;
  final String projectsLabel;
  final String toolsLabel;
  final String profileLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.navBackground,
        border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _NavItem(
                icon: LucideIcons.house,
                label: homeLabel,
                isSelected: visualIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: LucideIcons.briefcase,
                label: projectsLabel,
                isSelected: visualIndex == 1,
                onTap: () => onTap(1),
              ),
              // Camera FAB — center
              _CameraItem(onTap: () => onTap(2)),
              _NavItem(
                icon: LucideIcons.wrench,
                label: toolsLabel,
                isSelected: visualIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: LucideIcons.circleUser,
                label: profileLabel,
                isSelected: visualIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primary : AppColors.textTertiary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontFamily: 'Inter',
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraItem extends StatelessWidget {
  const _CameraItem({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(LucideIcons.camera, color: Colors.white, size: 22),
            ),
          ],
        ),
      ),
    );
  }
}
