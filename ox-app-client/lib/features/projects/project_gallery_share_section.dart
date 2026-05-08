import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_button.dart';
import '../../l10n/app_localizations.dart';
import 'gallery_links_provider.dart';

ProjectGalleryLink? _pickActiveLink(List<ProjectGalleryLink> links) {
  for (final l in links) {
    if (l.isActiveNow) return l;
  }
  return null;
}

/// Secção “galeria pública” — só deve ser montada quando `project.status == closed`.
class ProjectGalleryShareSection extends ConsumerStatefulWidget {
  const ProjectGalleryShareSection({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectGalleryShareSection> createState() =>
      _ProjectGalleryShareSectionState();
}

class _ProjectGalleryShareSectionState
    extends ConsumerState<ProjectGalleryShareSection> {
  bool _creating = false;
  bool _revoking = false;

  Future<void> _generate(AppLocalizations l) async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      await createProjectGalleryLink(ref, widget.projectId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.projectGalleryLinkReady),
          backgroundColor: AppColors.accent,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            UserErrorMessage.from(e, Localizations.localeOf(context)),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _copy(String url, AppLocalizations l) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.projectGalleryCopied)),
    );
  }

  Future<void> _share(String url, AppLocalizations l) async {
    await Share.share(url, subject: l.projectGalleryShareTitle);
  }

  Future<void> _confirmRevoke(
      ProjectGalleryLink link, AppLocalizations l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          l.projectGalleryRevokeTitle,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          l.projectGalleryRevokeBody,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontFamily: 'Inter',
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.projectGalleryRevokeCancel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.projectGalleryRevokeConfirm,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || _revoking) return;
    setState(() => _revoking = true);
    try {
      await revokeProjectGalleryLink(ref, widget.projectId, link.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.projectGalleryRevoked)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            UserErrorMessage.from(e, Localizations.localeOf(context)),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final async = ref.watch(projectGalleryLinksProvider(widget.projectId));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.link2, size: 18, color: AppColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.projectGalleryShareTitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.projectGalleryShareSubtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 16),
          async.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            ),
            error: (e, _) => Text(
              UserErrorMessage.from(e, Localizations.localeOf(context)),
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
            data: (links) {
              final active = _pickActiveLink(links);
              if (active == null) {
                return OxButton(
                  label: l.projectGalleryGenerate,
                  icon: LucideIcons.sparkles,
                  isLoading: _creating,
                  onPressed: _creating ? null : () => _generate(l),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    active.url,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.projectGalleryViews(active.views),
                    style: const TextStyle(
                      color: AppColors.textDisabled,
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OxButton(
                          label: l.projectGalleryCopy,
                          icon: LucideIcons.copy,
                          variant: OxButtonVariant.secondary,
                          onPressed: () => _copy(active.url, l),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Material(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => _share(active.url, l),
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: Icon(
                              LucideIcons.share2,
                              size: 20,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OxButton(
                    label: l.projectGalleryRevoke,
                    icon: LucideIcons.link2Off,
                    variant: OxButtonVariant.danger,
                    isLoading: _revoking,
                    onPressed: _revoking
                        ? null
                        : () => _confirmRevoke(active, l),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
