import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/profile_avatar.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_me_provider.dart';
import 'avatar_upload.dart';
import '../../l10n/app_localizations.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _avatarBusy = false;
  bool _pushEnabled = true;

  Future<void> _pickAndUpload(ImageSource source, AppLocalizations l) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 2048,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() => _avatarBusy = true);
    try {
      await uploadProfileAvatar(ref, file);
      ref.invalidate(authMeProvider);
    } catch (e) {
      debugPrint('avatar upload failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mapAvatarUploadError(e, l))));
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _confirmRemove(AppLocalizations l) async {
    final colors = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.bgSurface,
        title: Text(l.profilePhotoRemove,
            style: TextStyle(color: colors.textPrimary)),
        content: Text(
          l.profilePhotoRemoveMessage,
          style: TextStyle(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.profilePhotoRemove),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _avatarBusy = true);
    try {
      await clearProfileAvatar(ref);
      ref.invalidate(authMeProvider);
    } catch (e) {
      debugPrint('avatar clear failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mapAvatarUploadError(e, l))),
        );
      }
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  void _showAvatarSheet(AppLocalizations l, AuthMeUser? me) {
    final colors = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Icon(LucideIcons.image, color: colors.accent),
              title: Text(l.profilePhotoGallery),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUpload(ImageSource.gallery, l);
              },
            ),
            ListTile(
              leading: Icon(LucideIcons.camera, color: colors.accent),
              title: Text(l.profilePhotoCamera),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUpload(ImageSource.camera, l);
              },
            ),
            if ((me?.avatarUrl ?? '').isNotEmpty)
              ListTile(
                leading: Icon(LucideIcons.trash, color: colors.errorRed),
                title: Text(l.profilePhotoRemove,
                    style: TextStyle(color: colors.errorRed)),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmRemove(l);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, Locale currentLocale) {
    final colors = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.borderDefault,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Idioma / Language',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),
              ...supportedLocales.map((locale) {
                final isSelected =
                    locale.languageCode == currentLocale.languageCode;
                return GestureDetector(
                  onTap: () {
                    ref.read(localeProvider.notifier).setLocale(locale);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.emeraldDim
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? colors.emeraldAccent
                            : colors.borderDefault,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            localeDisplayNames[locale.languageCode] ??
                                locale.languageCode,
                            style: TextStyle(
                              color: isSelected
                                  ? colors.emeraldAccent
                                  : colors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              fontFamily: 'Inter',
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(LucideIcons.check,
                              size: 18, color: colors.emeraldAccent),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l = AppLocalizations.of(context)!;
    final authState = ref.watch(authControllerProvider);
    final meAsync = ref.watch(authMeProvider);
    final currentLocale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = Supabase.instance.client.auth.currentUser;
    final langName = localeDisplayNames[currentLocale.languageCode] ??
        currentLocale.languageCode;

    return Scaffold(
      body: meAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Text(
            user?.email ?? '',
            style: TextStyle(color: colors.textSecondary),
          ),
        ),
        data: (me) {
          final displayName = (me?.name.isNotEmpty == true
                  ? me!.name
                  : user?.email?.split('@').first) ??
              '';
          final emailLine =
              me?.email.isNotEmpty == true ? me!.email : (user?.email ?? '');

          return RefreshIndicator(
            color: colors.accent,
            onRefresh: () async => ref.invalidate(authMeProvider),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Header ──────────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                      child: Column(
                        children: [
                          // Avatar
                          GestureDetector(
                            onTap: _avatarBusy
                                ? null
                                : () => _showAvatarSheet(l, me),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Opacity(
                                  opacity: _avatarBusy ? 0.45 : 1,
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.fromBorderSide(
                                        BorderSide(
                                            color: colors.primaryBlue,
                                            width: 3),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: colors.primaryGlow,
                                          blurRadius: 20,
                                        ),
                                      ],
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: ProfileAvatar(
                                      radius: 42,
                                      imageUrl: me?.avatarUrl,
                                      label: displayName.isNotEmpty
                                          ? displayName
                                          : emailLine,
                                    ),
                                  ),
                                ),
                                if (_avatarBusy)
                                  const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Name
                          Text(
                            displayName.isNotEmpty ? displayName : emailLine,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Email
                          Text(
                            emailLine,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 14,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Ghost "Editar perfil" button
                          SizedBox(
                            height: 40,
                            child: OutlinedButton(
                              onPressed: _avatarBusy
                                  ? null
                                  : () => _showAvatarSheet(l, me),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colors.textSecondary,
                                side: BorderSide(
                                    color: colors.borderDefault),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24),
                              ),
                              child: const Text(
                                'Editar perfil',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Sections ────────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── CONTA ──
                          const _SectionLabel('CONTA'),
                          const SizedBox(height: 12),
                          _SectionCard(children: [
                            _SectionRow(
                              title: 'Informações pessoais',
                              onTap: () {},
                            ),
                            _SectionRow(
                              title: 'Alterar palavra-passe',
                              onTap: () {},
                            ),
                            _SectionRow(
                              icon: LucideIcons.globe,
                              title: 'Idioma',
                              trailingText: langName,
                              onTap: () =>
                                  _showLanguageSheet(context, currentLocale),
                            ),
                          ]),
                          const SizedBox(height: 28),

                          // ── PREFERÊNCIAS ──
                          const _SectionLabel('PREFERÊNCIAS'),
                          const SizedBox(height: 12),
                          _SectionCard(children: [
                            _SectionRow(
                              title: 'Notificações push',
                              trailing: Switch(
                                value: _pushEnabled,
                                onChanged: (v) =>
                                    setState(() => _pushEnabled = v),
                                activeThumbColor: Colors.white,
                                activeTrackColor: colors.primaryBlue,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor: colors.bgSubtle,
                              ),
                              showChevron: false,
                            ),
                            _SectionRow(
                              icon: LucideIcons.moon,
                              title: 'Tema',
                              trailing: Switch(
                                value: themeMode == ThemeMode.dark,
                                onChanged: (v) => ref
                                    .read(themeModeProvider.notifier)
                                    .state = v
                                    ? ThemeMode.dark
                                    : ThemeMode.light,
                                activeThumbColor: Colors.white,
                                activeTrackColor: colors.primaryBlue,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor: colors.bgSubtle,
                              ),
                              showChevron: false,
                            ),
                          ]),
                          const SizedBox(height: 28),

                          // ── SUPORTE ──
                          const _SectionLabel('SUPORTE'),
                          const SizedBox(height: 12),
                          _SectionCard(children: [
                            _SectionRow(
                              title: 'Ajuda & FAQ',
                              onTap: () {},
                            ),
                            _SectionRow(
                              title: 'Contactar suporte',
                              onTap: () {},
                            ),
                          ]),
                          const SizedBox(height: 28),

                          // ── Terminar sessão ──
                          _SectionCard(children: [
                            _SectionRow(
                              icon: LucideIcons.logOut,
                              iconColor: colors.errorRed,
                              title: l.profileLogoutButton,
                              titleColor: colors.errorRed,
                              titleWeight: FontWeight.w600,
                              showChevron: false,
                              trailing: authState is AsyncLoading
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colors.textMuted,
                                      ),
                                    )
                                  : null,
                              onTap: authState is AsyncLoading
                                  ? null
                                  : () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (dialogContext) => AlertDialog(
                                          backgroundColor: colors.bgSurface,
                                          title: Text(
                                            l.profileLogoutTitle,
                                            style: TextStyle(
                                                color: colors.textPrimary),
                                          ),
                                          content: Text(
                                            l.profileLogoutConfirm,
                                            style: TextStyle(
                                                color:
                                                    colors.textSecondary),
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(
                                                  dialogContext, false),
                                              child: Text(l.commonCancel),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.pop(
                                                  dialogContext, true),
                                              child: Text(
                                                l.profileLogoutTitle,
                                                style: TextStyle(
                                                    color:
                                                        colors.errorRed),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true && mounted) {
                                        ref
                                            .read(authControllerProvider
                                                .notifier)
                                            .signOut();
                                      }
                                    },
                            ),
                          ]),
                          const SizedBox(height: 96),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Private section widgets ───────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        label,
        style: TextStyle(
          color: colors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Container(height: 1, color: colors.bgBase),
          ],
        ],
      ),
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({
    required this.title,
    this.icon,
    this.iconColor,
    this.trailingText,
    this.trailing,
    this.titleColor,
    this.titleWeight,
    this.showChevron = true,
    this.onTap,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final String? trailingText;
  final Widget? trailing;
  final Color? titleColor;
  final FontWeight? titleWeight;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: iconColor ?? colors.textSecondary,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: titleColor ?? colors.textPrimary,
                    fontSize: 15,
                    fontWeight: titleWeight ?? FontWeight.w400,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 14,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (trailing != null) trailing!,
              if (trailing == null && showChevron)
                Icon(
                  LucideIcons.chevronRight,
                  size: 20,
                  color: colors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
