import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/errors/user_error_message.dart';
import '../../core/l10n/language_selector_widget.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_button.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_loading.dart';
import '../../core/router/main_shell.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../execution/native_camera_helpers.dart';
import 'avatar_upload.dart';
import 'profile_provider.dart';
import 'stripe_connect_provider.dart';

class WorkerProfileScreen extends ConsumerStatefulWidget {
  const WorkerProfileScreen({super.key});

  @override
  ConsumerState<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends ConsumerState<WorkerProfileScreen> {
  bool _avatarBusy = false;

  Future<void> _pickAndUpload(ImageSource source, AppLocalizations t) async {
    final ctx = context;
    final XFile? file;
    if (source == ImageSource.camera) {
      // ignore: use_build_context_synchronously
      file = await openNativeCameraPhoto(ctx);
    } else {
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
        imageQuality: 85,
      );
    }
    if (file == null || !mounted) return;
    setState(() => _avatarBusy = true);
    try {
      await uploadProfileAvatar(ref, file);
      ref.invalidate(workerProfileProvider);
    } catch (e) {
      debugPrint('avatar upload failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mapAvatarUploadError(e, t))));
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _confirmRemove(AppLocalizations t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.ox.surface,
        title: Text(t.profilePhotoRemove,
            style: TextStyle(color: ctx.ox.textStrong)),
        content: Text(
          t.profilePhotoRemoveMessage,
          style: TextStyle(color: ctx.ox.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.profilePhotoRemove),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _avatarBusy = true);
    try {
      await clearProfileAvatar(ref);
      ref.invalidate(workerProfileProvider);
    } catch (e) {
      debugPrint('avatar clear failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mapAvatarUploadError(e, t))),
        );
      }
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  void _showAvatarSheet(AppLocalizations t, WorkerProfileModel? worker) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.ox.surface,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        // useSafeArea sem isScrollControlled não aplica inset inferior;
        // somamos barra do Android + chrome do MainShell (nav + FAB câmera).
        final bottomInset = MediaQuery.viewPaddingOf(ctx).bottom +
            kMainShellBottomChrome;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading:
                    const Icon(LucideIcons.image, color: AppColors.primary),
                title: Text(t.profilePhotoGallery),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUpload(ImageSource.gallery, t);
                },
              ),
              ListTile(
                leading:
                    const Icon(LucideIcons.camera, color: AppColors.primary),
                title: Text(t.profilePhotoCamera),
                onTap: () {
                  Navigator.pop(ctx);
                  // aguarda o sheet fechar completamente antes de abrir a câmera
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _pickAndUpload(ImageSource.camera, t);
                  });
                },
              ),
              if ((worker?.avatarUrl ?? '').isNotEmpty)
                ListTile(
                  leading:
                      const Icon(LucideIcons.trash, color: AppColors.error),
                  title: Text(
                    t.profilePhotoRemove,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmRemove(t);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final workerAsync = ref.watch(workerProfileProvider);

    return Scaffold(
      appBar: OxAppBar(
        title: t.profileTitle,
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.logOut, size: 20),
            color: AppColors.error,
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (dialogContext) {
                  final dt = AppLocalizations.of(dialogContext)!;
                  return AlertDialog(
                    backgroundColor: dialogContext.ox.surface,
                    title: Text(
                      dt.profileLogoutTitle,
                      style: TextStyle(
                        color: dialogContext.ox.textStrong,
                        fontFamily: 'Inter',
                      ),
                    ),
                    content: Text(
                      dt.profileLogoutConfirm,
                      style: TextStyle(
                        color: dialogContext.ox.textMuted,
                        fontFamily: 'Inter',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: Text(dt.commonCancel),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: Text(
                          dt.profileLogoutTitle,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  );
                },
              );
              if (confirm == true) {
                try {
                  await ref.read(authControllerProvider.notifier).signOut();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(t.profileSignoutError(e.toString())),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }

                if (context.mounted) {
                  context.go('/login');
                }
              }
            },
          ),
        ],
      ),
      body: workerAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            children: [
              OxShimmerBox(width: double.infinity, height: 120, borderRadius: 16),
              SizedBox(height: 16),
              OxShimmerBox(width: double.infinity, height: 80, borderRadius: 16),
            ],
          ),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: OxEmptyState(
              icon: LucideIcons.userRoundX,
              title: _isProfileAccessError(e)
                  ? 'Perfil ainda nao disponivel'
                  : 'Nao foi possivel carregar seu perfil',
              subtitle: _isProfileAccessError(e)
                  ? 'Seu acesso de worker ainda pode estar sendo configurado. Tente novamente em alguns instantes.'
                  : UserErrorMessage.from(e, Localizations.localeOf(context)),
            ),
          ),
        ),
        data: (worker) => RefreshIndicator(
          color: AppColors.accent,
          onRefresh: () async => ref.invalidate(workerProfileProvider),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: context.ox.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.ox.divider),
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: _avatarBusy ? 0.45 : 1,
                          child: ProfileAvatar(
                            radius: 40,
                            imageUrl: worker?.avatarUrl,
                            label: worker?.name ?? worker?.email ?? 'W',
                            onTap: _avatarBusy
                                ? null
                                : () => _showAvatarSheet(t, worker),
                          ),
                        ),
                        if (_avatarBusy)
                          const SizedBox(
                            width: 36,
                            height: 36,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.profilePhotoChangeHint,
                      style: TextStyle(
                        color: context.ox.textMuted,
                        fontSize: 12,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      worker?.name ?? t.defaultWorkerName,
                      style: TextStyle(
                        color: context.ox.textStrong,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    if (worker?.email != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        worker!.email!,
                        style: TextStyle(
                          color: context.ox.textMuted,
                          fontFamily: 'Inter',
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(5, (i) {
                          final full = (worker?.rating ?? 0).floor();
                          return Icon(
                            LucideIcons.star,
                            size: 20,
                            color: i < full
                                ? AppColors.warning
                                : context.ox.textMuted,
                          );
                        }),
                        const SizedBox(width: 8),
                        Text(
                          worker?.rating.toStringAsFixed(1) ?? '0.0',
                          style: TextStyle(
                            color: context.ox.textStrong,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (worker != null) ...[
                _SkillsSection(worker: worker),
                const SizedBox(height: 16),
              ],

              const _RecebimentosShortcut(),
              const SizedBox(height: 16),

              const LanguageSelectorWidget(),
              const SizedBox(height: 16),

              const _ThemeToggleCard(),
              const SizedBox(height: 16),

              OxButton(
                label: (worker?.available ?? false)
                    ? t.profileMarkUnavailable
                    : t.profileMarkAvailable,
                variant: (worker?.available ?? false)
                    ? OxButtonVariant.secondary
                    : OxButtonVariant.primary,
                icon: LucideIcons.circle,
                onPressed: () => ref
                    .read(workerProfileNotifierProvider.notifier)
                    .toggleAvailability(!(worker?.available ?? false)),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

bool _isProfileAccessError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    return status == 403 || status == 404;
  }
  return false;
}

class _SkillsSection extends ConsumerWidget {
  const _SkillsSection({required this.worker});
  final WorkerProfileModel worker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final skillsAsync = ref.watch(predefinedSkillsProvider);
    final notifierState = ref.watch(workerProfileNotifierProvider);
    final isSaving = notifierState.isLoading;

    return skillsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (predefined) {
        if (predefined.isEmpty) return const SizedBox.shrink();

        final selected = worker.skills.map((s) => s.toLowerCase()).toSet();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.ox.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.ox.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.profileSkillsSection,
                      style: TextStyle(
                        color: context.ox.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  if (isSaving)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: predefined.map((skill) {
                  final isSelected = selected.contains(skill.name.toLowerCase());
                  return GestureDetector(
                    onTap: isSaving
                        ? null
                        : () {
                            final newSelected = Set<String>.from(selected);
                            if (isSelected) {
                              newSelected.remove(skill.name.toLowerCase());
                            } else {
                              newSelected.add(skill.name.toLowerCase());
                            }
                            ref
                                .read(workerProfileNotifierProvider.notifier)
                                .updateSkills(newSelected.toList());
                          },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.accent.withValues(alpha: 0.15)
                            : context.ox.surface2,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.accent.withValues(alpha: 0.6)
                              : context.ox.divider,
                        ),
                      ),
                      child: Text(
                        skill.label,
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.accent
                              : context.ox.textMuted,
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (selected.isEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  t.profileSkillsHint,
                  style: TextStyle(
                    color: context.ox.textMuted,
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ThemeToggleCard extends ConsumerWidget {
  const _ThemeToggleCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return GestureDetector(
      onTap: () => ref.read(themeModeProvider.notifier).toggle(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isDark ? LucideIcons.moon : LucideIcons.sun,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tema',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontFamily: 'Inter',
                    ),
                  ),
                  Text(
                    isDark ? 'Escuro' : 'Claro',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
            // Toggle switch
            GestureDetector(
              onTap: () => ref.read(themeModeProvider.notifier).toggle(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 28,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.primary : context.ox.surface3,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment:
                        isDark ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecebimentosShortcut extends ConsumerWidget {
  const _RecebimentosShortcut();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(connectStatusProvider);

    final (statusLabel, statusColor) = statusAsync.when(
      loading: () => ('…', AppColors.textDisabled),
      error: (_, __) => ('Erro', AppColors.error),
      data: (s) => switch (s.status) {
        'active' => ('Conta ativa', AppColors.accent),
        'pending' => ('Pendente', AppColors.warning),
        'restricted' => ('Restrita', AppColors.error),
        _ => ('Não configurada', AppColors.textDisabled),
      },
    );

    return GestureDetector(
      onTap: () => context.push('/payments'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: context.ox.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.ox.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(LucideIcons.landmark, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recebimentos',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.ox.textStrong,
                      fontFamily: 'Inter',
                    ),
                  ),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      color: statusColor,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18, color: context.ox.textMuted),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: context.ox.textMuted),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: TextStyle(
              color: context.ox.textMuted,
              fontSize: 13,
              fontFamily: 'Inter',
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }
}
