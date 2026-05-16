import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/l10n/language_selector_widget.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_controller.dart';

class InspectorProfileScreen extends ConsumerWidget {
  const InspectorProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? '—';
    final name = (user?.userMetadata?['full_name'] as String?) ?? email;
    final isDark = ref.watch(themeModeProvider.notifier).isDark;

    return Scaffold(
      appBar: OxAppBar(title: t.profileScreenTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: context.ox.textStrong,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Inspetor de Qualidade',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    color: context.ox.textMuted,
                    fontSize: 13,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Theme toggle
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => ref.read(themeModeProvider.notifier).toggle(),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.ox.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.ox.divider),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isDark ? LucideIcons.sun : LucideIcons.moon,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isDark ? t.themeToggleLight : t.themeToggleDark,
                      style: TextStyle(
                        color: context.ox.textStrong,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Switch(
                    value: isDark,
                    onChanged: (_) =>
                        ref.read(themeModeProvider.notifier).toggle(),
                    activeTrackColor: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Language selector
          const LanguageSelectorWidget(),
          const SizedBox(height: 24),
          Divider(color: context.ox.divider),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(LucideIcons.logOut, color: AppColors.error),
            title: Text(
              t.logoutButton,
              style: const TextStyle(
                color: AppColors.error,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
            onTap: () async {
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
