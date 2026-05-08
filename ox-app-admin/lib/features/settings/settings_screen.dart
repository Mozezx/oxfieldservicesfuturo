import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(adminLocaleProvider);
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: OxAppBar(title: t.settingsTitle),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          OxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.quickActions,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.handyman_outlined, size: 18),
                      label: Text(t.toolsTitle),
                      onPressed: () => context.go('/tools'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.psychology_outlined, size: 18),
                      label: Text(t.skillsTitle),
                      onPressed: () => context.go('/skills'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.notifications_active_outlined, size: 18),
                      label: Text(t.notificationsTitle),
                      onPressed: () => context.go('/notifications'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.language,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.selectLanguage,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Locale>(
                  initialValue: locale,
                  items: const [
                    DropdownMenuItem(value: Locale('pt'), child: Text('Português')),
                    DropdownMenuItem(value: Locale('en'), child: Text('English')),
                    DropdownMenuItem(value: Locale('es'), child: Text('Español')),
                    DropdownMenuItem(value: Locale('nl'), child: Text('Nederlands')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(adminLocaleProvider.notifier).setLocale(value);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
