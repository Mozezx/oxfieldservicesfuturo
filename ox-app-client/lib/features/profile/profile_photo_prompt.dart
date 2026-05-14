import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_me_provider.dart';
import 'avatar_upload.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../l10n/app_localizations.dart';

class ProfilePhotoGate extends ConsumerStatefulWidget {
  const ProfilePhotoGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ProfilePhotoGate> createState() => _ProfilePhotoGateState();
}

class _ProfilePhotoGateState extends ConsumerState<ProfilePhotoGate> {
  bool _dialogScheduled = false;

  Future<void> _maybeShowPrompt(AuthMeUser? me) async {
    if (me == null || me.unsynced || me.avatarUrl != null) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(kProfilePhotoPromptDismissedKey) == true) return;
    if (_dialogScheduled || !mounted) return;
    _dialogScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showProfilePhotoPromptDialog(context, ref);
      if (mounted) setState(() => _dialogScheduled = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthMeUser?>>(authMeProvider, (previous, next) {
      if (next.hasValue && next.value == null) {
        _dialogScheduled = false;
      }
      next.whenData((me) => unawaited(_maybeShowPrompt(me)));
    });

    return widget.child;
  }
}

Future<void> showProfilePhotoPromptDialog(BuildContext context, WidgetRef ref) async {
  final colors = context.colors;
  // Context is above MaterialApp (ProfilePhotoGate); use lookup + locale, not AppLocalizations.of(context).
  final l = lookupAppLocalizations(ref.read(localeProvider));
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: colors.surface,
      title: Text(
        l.profilePhotoPromptTitle,
        style: TextStyle(color: colors.textPrimary),
      ),
      content: Text(
        l.profilePhotoPromptBody,
        style: TextStyle(color: colors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool(kProfilePhotoPromptDismissedKey, true);
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          child: Text(l.profilePhotoPromptLater),
        ),
        TextButton(
          onPressed: () async {
            Navigator.of(ctx).pop();
            final picker = ImagePicker();
            final file = await picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: 2048,
              imageQuality: 85,
            );
            if (file == null) return;
            if (!context.mounted) return;
            await _runUpload(context, ref, file);
          },
          child: Text(l.profilePhotoGallery),
        ),
        TextButton(
          onPressed: () async {
            Navigator.of(ctx).pop();
            final picker = ImagePicker();
            final file = await picker.pickImage(
              source: ImageSource.camera,
              maxWidth: 2048,
              imageQuality: 85,
            );
            if (file == null) return;
            if (!context.mounted) return;
            await _runUpload(context, ref, file);
          },
          child: Text(l.profilePhotoCamera),
        ),
      ],
    ),
  );
}

Future<void> _runUpload(BuildContext context, WidgetRef ref, XFile file) async {
  final l = lookupAppLocalizations(ref.read(localeProvider));
  try {
    await uploadProfileAvatar(ref, file);
    ref.invalidate(authMeProvider);
  } catch (e) {
    debugPrint('avatar upload failed: $e');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mapAvatarUploadError(e, l))));
  }
}
