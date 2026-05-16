import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../features/auth/auth_me_provider.dart';
import '../../features/notifications/notifications_provider.dart';
import '../../l10n/app_localizations.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final unreadAsync = ref.watch(unreadNotificationsCountProvider);
    final unread = unreadAsync.maybeWhen(data: (c) => c, orElse: () => 0);
    final meAsync = ref.watch(authMeProvider);
    final me = meAsync.valueOrNull;
    final label = (me?.name.isNotEmpty == true
            ? me!.name
            : me?.email.isNotEmpty == true
                ? me!.email
                : Supabase.instance.client.auth.currentUser?.email) ??
        '';

    final items = [
      _NavItem(
        icon: LucideIcons.folderOpen,
        label: l.navProjects,
        index: 0,
      ),
      _NavItem(
        icon: LucideIcons.bell,
        label: l.navNotifications,
        index: 1,
        badge: unread,
      ),
      _NavItem(
        icon: LucideIcons.user,
        label: l.navProfile,
        index: 2,
        avatarUrl: me?.avatarUrl,
        avatarLabel: label,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _FloatingNavBar(
        items: items,
        currentIndex: navigationShell.currentIndex,
        onTap: navigationShell.goBranch,
        onRedeemTap: () => context.push('/redeem'),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    this.badge = 0,
    this.avatarUrl,
    this.avatarLabel = '',
  });

  final IconData icon;
  final String label;
  final int index;
  final int badge;
  final String? avatarUrl;
  final String avatarLabel;
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.onRedeemTap,
  });

  final List<_NavItem> items;
  final int currentIndex;
  final void Function(int) onTap;
  final VoidCallback onRedeemTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).padding.bottom + 12,
        top: 8,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: colors.bgElevated.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: colors.borderDefault,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x50000000),
                  blurRadius: 32,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ...items.take(2).map((item) {
                  final isActive = currentIndex == item.index;
                  return _NavItemWidget(
                    item: item,
                    isActive: isActive,
                    onTap: () => onTap(item.index),
                  );
                }),
                GestureDetector(
                  onTap: onRedeemTap,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Icon(
                      LucideIcons.link,
                      size: 22,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                ...items.skip(2).map((item) {
                  final isActive = currentIndex == item.index;
                  return _NavItemWidget(
                    item: item,
                    isActive: isActive,
                    onTap: () => onTap(item.index),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemWidget extends StatelessWidget {
  const _NavItemWidget({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  final _NavItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 18 : 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isActive ? colors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildIcon(colors),
            if (isActive) ...[
              const SizedBox(width: 6),
              Text(
                item.label,
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIcon(AppThemeColors colors) {
    if (item.avatarUrl != null || item.avatarLabel.isNotEmpty) {
      if (item.index == 2) {
        return ProfileAvatar(
          radius: 13,
          imageUrl: item.avatarUrl,
          label: item.avatarLabel,
          emphasizeBorder: isActive,
        );
      }
    }

    Widget icon = Icon(
      item.icon,
      size: 22,
      color: isActive ? colors.primary : colors.textSecondary,
    );

    if (item.badge > 0) {
      icon = Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: Color(0xFFEF4444),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                item.badge > 9 ? '9+' : '${item.badge}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return icon;
  }
}
