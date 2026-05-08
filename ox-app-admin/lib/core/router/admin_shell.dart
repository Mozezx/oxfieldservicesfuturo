import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.space_dashboard_rounded), label: t.navDashboard),
          NavigationDestination(icon: const Icon(Icons.workspaces_outline), label: t.navProjects),
          NavigationDestination(icon: const Icon(Icons.groups_2_outlined), label: t.navWorkers),
          NavigationDestination(icon: const Icon(Icons.groups_3_outlined), label: t.navCrews),
          NavigationDestination(icon: const Icon(Icons.handyman_outlined), label: t.toolsTitle),
          NavigationDestination(icon: const Icon(Icons.account_balance_wallet_outlined), label: t.navPayments),
          NavigationDestination(icon: const Icon(Icons.notifications_active_outlined), label: t.notificationsTitle),
          NavigationDestination(icon: const Icon(Icons.settings_suggest_outlined), label: t.navSettings),
        ],
      ),
    );
  }
}
