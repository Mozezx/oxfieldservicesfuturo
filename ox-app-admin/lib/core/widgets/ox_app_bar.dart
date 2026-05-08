import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notifications/notifications_provider.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

class OxAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const OxAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.showNotifications = true,
  });

  final String? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showNotifications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(adminUnreadNotificationsProvider).valueOrNull ?? 0;
    final trailing = <Widget>[
      if (showNotifications)
        IconButton(
          tooltip: AppLocalizations.of(context).notificationsTitle,
          onPressed: () => context.push('/notifications'),
          icon: Badge.count(
            isLabelVisible: unreadCount > 0,
            count: unreadCount,
            child: const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
          ),
        ),
      ...?actions,
    ];

    return AppBar(
      backgroundColor: AppColors.navBackground,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      leading: leading,
      title: title != null
          ? Text(
              title!,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'Inter',
              ),
            )
          : null,
      actions: trailing,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
