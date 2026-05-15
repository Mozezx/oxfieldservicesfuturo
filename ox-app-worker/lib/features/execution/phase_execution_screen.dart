import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:signature/signature.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/video_evidence_thumb.dart';
import '../../core/widgets/ox_cached_network_image.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_badge.dart';
import '../../core/widgets/ox_button.dart';
import '../../core/sync/evidence_sync.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../l10n/app_localizations.dart';
import 'execution_provider.dart';
import 'native_camera_helpers.dart';
import 'voice_comment_sheet.dart';

Color _phaseStatusColor(String status) {
  switch (status) {
    case 'in_progress':
      return AppColors.primary;
    case 'under_review':
      return AppColors.warning;
    case 'completed':
      return AppColors.success;
    case 'rejected':
      return AppColors.error;
    default:
      return AppColors.textDisabled;
  }
}

/// Enqueues start-phase once when the screen opens on a pending phase so the
/// worker does not need to tap "Start phase".
class _AutoStartPendingPhase extends ConsumerStatefulWidget {
  const _AutoStartPendingPhase({required this.phaseId});

  final String phaseId;

  @override
  ConsumerState<_AutoStartPendingPhase> createState() =>
      _AutoStartPendingPhaseState();
}

class _AutoStartPendingPhaseState
    extends ConsumerState<_AutoStartPendingPhase> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final phase = await ref.read(phaseExecutionProvider(widget.phaseId).future);
    if (!mounted || phase == null || phase.status != 'pending') return;
    await ref.read(startPhaseProvider(widget.phaseId).notifier).startPhase();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

String _phaseChecklistLabel(AppLocalizations t, String key) {
  switch (key) {
    case 'materials':
      return t.phaseChecklistItemMaterials;
    case 'ppe':
      return t.phaseChecklistItemPpe;
    case 'work_started':
      return t.phaseChecklistItemWorkStarted;
    case 'safety':
      return t.phaseChecklistItemSafety;
    case 'photo_doc':
      return t.phaseChecklistItemPhotoDoc;
    default:
      return key;
  }
}

class PhaseExecutionScreen extends ConsumerWidget {
  const PhaseExecutionScreen({super.key, this.phaseId});

  final String? phaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;

    if (phaseId == null) {
      return const _NoActivePhaseScreen();
    }

    final phaseAsync = ref.watch(phaseExecutionProvider(phaseId!));
    final checklist = ref.watch(checklistProvider(phaseId!));
    final submitState = ref.watch(phaseSubmitProvider(phaseId!));
    final draft = ref.watch(evidenceDraftProvider(phaseId!));
    final submitProgress = ref.watch(phaseSubmitProgressProvider(phaseId!));
    final startState = ref.watch(startPhaseProvider(phaseId!));
    final outboxAsync = ref.watch(phaseOutboxStatusProvider(phaseId!));
    final signaturesAsync = ref.watch(phaseSignaturesProvider(phaseId!));
    final signatureSubmitState = ref.watch(phaseSignatureSubmitProvider);

    ref.listen(phaseSubmitProvider(phaseId!), (previous, next) {
      final triggeredByAction = previous is AsyncLoading;
      if (!triggeredByAction) return;

      if (next is AsyncError) {
        final e = next.error;
        final msg = e is PhaseNotFoundException
            ? t.phaseErrorNotFound
            : e is PhaseSubmitPreconditionException
                ? t.phaseErrorNeedEvidenceBeforeSubmit
                : e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.error,
          ),
        );
      } else if (next is AsyncData) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.phaseSubmittedSuccess),
            backgroundColor: AppColors.accent,
          ),
        );
        context.go('/home');
      }
    });

    ref.listen(startPhaseProvider(phaseId!), (previous, next) {
      final triggeredByAction = previous is AsyncLoading;
      if (!triggeredByAction) return;

      if (next is AsyncError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      } else if (next is AsyncData) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.phaseStartedSuccess),
            backgroundColor: AppColors.accent,
          ),
        );
      }
    });

    return Scaffold(
      appBar: OxAppBar(title: t.phaseExecutionTitle),
      body: phaseAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
          child: Text(
            t.commonErrorWithMessage(e.toString()),
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (phase) {
          if (phase == null) {
            return const _NoActivePhaseScreen();
          }
          final checklistItems = phase.checklistItems.isNotEmpty
              ? phase.checklistItems
              : kPhaseChecklistKeys
                  .map(
                    (key) => PhaseChecklistItemModel(
                      key: key,
                      label: _phaseChecklistLabel(t, key),
                      requiresPhoto: key == 'photo_doc',
                      order: 0,
                    ),
                  )
                  .toList();
          final checklistKeys = checklistItems.map((item) => item.key).toList();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref
                .read(checklistProvider(phaseId!).notifier)
                .syncKeys(checklistKeys);
          });
          final allChecklistChecked =
              checklistKeys.isNotEmpty && checklistKeys.every((k) => checklist[k] == true);

          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async {
              ref.invalidate(phaseExecutionProvider(phaseId!));
              await ref.read(phaseExecutionProvider(phaseId!).future);
              final refreshed =
                  ref.read(phaseExecutionProvider(phaseId!)).valueOrNull;
              if (refreshed?.status == 'pending' && context.mounted) {
                await ref
                    .read(startPhaseProvider(phaseId!).notifier)
                    .startPhase();
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 5,
                            decoration: BoxDecoration(
                              color: _phaseStatusColor(phase.status),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(16),
                                bottomLeft: Radius.circular(16),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          t.phaseOrderAndName(phase.order, phase.name),
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            fontFamily: 'Inter',
                                          ),
                                        ),
                                      ),
                                      OxBadge(
                                        label: _phaseLabel(t, phase.status),
                                        status: phaseStatusToBadge(phase.status),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    t.phaseAmountLabel(phase.amount.toStringAsFixed(2)),
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontFamily: 'Inter',
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Banner de rejeição — exibido quando o inspetor devolveu a fase
                  if (phase.status == 'in_progress' &&
                      phase.rejectionComment != null &&
                      phase.rejectionComment!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(LucideIcons.alertCircle,
                              size: 18, color: AppColors.error),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Fase devolvida para correção',
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  phase.rejectionComment!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // Banner de revisão — exibido quando a fase está aguardando inspeção
                  if (phase.status == 'under_review') ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(LucideIcons.clock,
                              size: 18, color: AppColors.warning),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Fase enviada para inspeção de qualidade. Aguardando aprovação do inspetor.',
                              style: TextStyle(
                                color: AppColors.warning,
                                fontSize: 13,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (submitState is AsyncLoading &&
                      submitProgress != null) ...[
                    const SizedBox(height: 20),
                    LinearProgressIndicator(
                      value: submitProgress.value,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: AppColors.surface2,
                      color: AppColors.accent,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(submitProgress.value * 100).round()}% • ${submitProgress.stepLabel == 'queueing' ? t.phaseUploadQueueing : submitProgress.stepLabel == 'upload_photo' ? t.phaseUploadPhoto : submitProgress.stepLabel == 'upload_video' ? t.phaseUploadVideo : t.phaseUploadFinishing}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  outboxAsync.when(
                    data: (status) {
                      if (!status.hasPending &&
                          !status.hasFailed &&
                          !status.inProgress) {
                        return const SizedBox.shrink();
                      }
                      final message = status.inProgress
                          ? t.phaseOutboxSyncing
                          : status.hasFailed
                              ? t.phaseOutboxFailed
                              : t.phaseOutboxPending;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: status.hasFailed
                                ? AppColors.error.withValues(alpha: 0.1)
                                : AppColors.accent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: status.hasFailed
                                  ? AppColors.error.withValues(alpha: 0.4)
                                  : AppColors.accent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                status.hasFailed
                                    ? LucideIcons.alertTriangle
                                    : LucideIcons.cloudUpload,
                                size: 16,
                                color: status.hasFailed
                                    ? AppColors.error
                                    : AppColors.accent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  message,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => ref
                                    .read(evidenceSyncServiceProvider)
                                    .flushQueue(),
                                child: Text(t.phaseOutboxSendNow),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  Text(
                    t.phaseChecklist,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...checklistItems.map((item) => _ChecklistItem(
                        label: item.requiresPhoto
                            ? '${item.label} (${t.phaseAiChecklistRequiresPhoto})'
                            : item.label,
                        checked: checklist[item.key] ?? false,
                        onTap: () => ref
                            .read(checklistProvider(phaseId!).notifier)
                            .toggle(item.key),
                      )),
                  if (draft.aiWalkthroughChecklist.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      t.phaseAiChecklistTitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(
                      draft.aiWalkthroughChecklist.length,
                      (index) {
                        final item = draft.aiWalkthroughChecklist[index];
                        return _ChecklistItem(
                          label: item.requiresPhoto
                              ? '${item.label} (${t.phaseAiChecklistRequiresPhoto})'
                              : item.label,
                          checked: item.checked,
                          onTap: () => ref
                              .read(evidenceDraftProvider(phaseId!).notifier)
                              .toggleAiWalkthroughChecklistItem(index),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 28),
                  if (phase.status == 'pending') ...[
                    _AutoStartPendingPhase(phaseId: phase.id),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: startState is AsyncLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.accent,
                                    ),
                                  )
                                : const Icon(LucideIcons.zap,
                                    size: 20, color: AppColors.accent),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: startState is AsyncError
                                ? Text(
                                    startState.error.toString(),
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 13,
                                      fontFamily: 'Inter',
                                    ),
                                  )
                                : Text(
                                    t.phaseStartingAutomatically,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          t.phaseEvidences,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                            fontFamily: 'Inter',
                          ),
                        ),
                        Text(
                          t.phaseEvidenceCount(
                            phase.imageEvidenceCount + draft.pendingImageCount,
                            phase.videoEvidenceCount + draft.pendingVideoCount,
                          ),
                          style: TextStyle(
                            color: phase.canSubmit
                                ? AppColors.accent
                                : AppColors.warning,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (phase.evidences.isNotEmpty) ...[
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: phase.evidences.length,
                        itemBuilder: (ctx, i) {
                          final evidence = phase.evidences[i];
                          return GestureDetector(
                            onTap: () {
                              final q = <String, String>{
                                'url': evidence.url,
                                'type': evidence.type,
                              };
                              if (evidence.latitude != null) {
                                q['lat'] = evidence.latitude!.toString();
                              }
                              if (evidence.longitude != null) {
                                q['lng'] = evidence.longitude!.toString();
                              }
                              if (evidence.aiCaption != null &&
                                  evidence.aiCaption!.isNotEmpty) {
                                q['aiCaption'] = evidence.aiCaption!;
                              }
                              context.push(
                                Uri(
                                  path: '/execution/evidence/${evidence.id}',
                                  queryParameters: q,
                                ).toString(),
                              );
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final w = constraints.maxWidth;
                                  final h = constraints.maxHeight;
                                  final isVideo =
                                      evidence.type.startsWith('video/');
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (isVideo)
                                        VideoEvidenceThumb(
                                          videoUrl:
                                              ApiEndpoints.resolvePublicMediaUrl(
                                            evidence.url,
                                          ),
                                          width: w,
                                          height: h,
                                          borderRadius: 8,
                                        )
                                      else
                                        OxCachedNetworkImage(
                                          imageUrl:
                                              ApiEndpoints.resolvePublicMediaUrl(
                                            evidence.url,
                                          ),
                                          width: w,
                                          height: h,
                                          fit: BoxFit.cover,
                                          placeholderBorderRadius: 8,
                                          errorWidget: (_, __, ___) =>
                                              Container(
                                            color: AppColors.surface2,
                                            child: const Icon(
                                              LucideIcons.image,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      Container(
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.transparent,
                                              Color(0xCC092F3D),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (phase.status == 'in_progress')
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (draft.hasRequiredMedia) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(LucideIcons.checkCircle2, size: 14, color: AppColors.success),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      t.phaseDraftReady(
                                        draft.pendingImageCount,
                                        draft.pendingVideoCount,
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.success,
                                        fontSize: 12,
                                        fontFamily: 'Inter',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ] else ...[
                            Text(
                              t.phaseSelectAtLeastPhotoAndVideo,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _showAddContentSheet(
                                  context,
                                  ref,
                                  phase.id,
                                  t,
                                ),
                                icon: const Icon(LucideIcons.camera, size: 18),
                                label: Text(t.phaseAddPhotoOrVideo),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  minimumSize: const Size.fromHeight(52),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (draft.normalizedMedia.isNotEmpty) ...[
                              Text(
                                t.phaseLocalQueueSummary(
                                  draft.normalizedMedia.length,
                                  draft.pendingImageCount,
                                  draft.pendingVideoCount,
                                ),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 96,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: draft.normalizedMedia.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                                  itemBuilder: (_, index) {
                                    final media = draft.normalizedMedia[index];
                                    return _LocalMediaThumb(
                                      filePath: media.path,
                                      isVideo: media.isVideo,
                                      onRemove: () => ref
                                          .read(evidenceDraftProvider(phase.id).notifier)
                                          .removeMediaAt(index),
                                    );
                                  },
                                ),
                              ),
                            ],
                        ],
                      ),
                    if (phase.status == 'in_progress') ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await _runAiWalkthrough(context, ref, phase.id, t);
                        },
                        icon: const Icon(LucideIcons.mic, size: 18),
                        label: Text(t.phaseAiWalkthroughButton),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          foregroundColor: AppColors.accent,
                          side: BorderSide(
                            color: AppColors.accent.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    signaturesAsync.when(
                      data: (signatures) {
                        final alreadySigned = signatures.isNotEmpty;
                        final canSign = phase.status == 'in_progress' &&
                            allChecklistChecked &&
                            !alreadySigned;
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    alreadySigned
                                        ? LucideIcons.badgeCheck
                                        : LucideIcons.fileSignature,
                                    size: 18,
                                    color: alreadySigned
                                        ? AppColors.accent
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    alreadySigned
                                        ? t.phaseSignatureDoneTitle
                                        : t.phaseSignatureTitle,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                alreadySigned
                                    ? t.phaseSignatureDoneSubtitle
                                    : t.phaseSignaturePendingSubtitle,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontFamily: 'Inter',
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: canSign
                                    ? () => _showSignatureSheet(
                                          context,
                                          ref,
                                          phase.id,
                                        )
                                    : null,
                                icon: const Icon(LucideIcons.penLine, size: 18),
                                label: Text(t.phaseSignConclusionAction),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 20),
                    if (phase.status == 'in_progress')
                      OxButton(
                        label: t.phaseSubmitButton,
                        icon: LucideIcons.send,
                        isLoading: submitState is AsyncLoading ||
                            signatureSubmitState is AsyncLoading,
                        onPressed: ((phase.canSubmit &&
                                    phase.status == 'in_progress') ||
                                (phase.status == 'in_progress' &&
                                    draft.hasRequiredMedia))
                            ? () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => const _SubmitConfirmDialog(),
                                );
                                if (confirm == true) {
                                  ref
                                      .read(phaseSubmitProvider(phase.id)
                                          .notifier)
                                      .submitForReview();
                                }
                              }
                            : null,
                      ),
                    if (phase.status == 'in_progress' &&
                        !((phase.canSubmit && phase.status == 'in_progress') ||
                            (phase.status == 'in_progress' &&
                                draft.hasRequiredMedia)))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          t.phaseAddRequiredMedia,
                          style: TextStyle(
                            color:
                                AppColors.textSecondary.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontFamily: 'Inter',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSignatureSheet(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
  ) async {
    final signatureController = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
    final nameController = TextEditingController();
    var isSubmitting = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final canConfirm = signatureController.isNotEmpty &&
                nameController.text.trim().isNotEmpty &&
                !isSubmitting;
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.phaseSignSheetTitle,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 180,
                            width: double.infinity,
                            child: Signature(
                              controller: signatureController,
                              backgroundColor: Colors.white,
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              AppLocalizations.of(context)!.phaseSignAboveHint,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      onChanged: (_) => setModalState(() {}),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontFamily: 'Inter',
                      ),
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.registerNameLabel,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppLocalizations.of(context)!.phaseResponsibleRole,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: isSubmitting
                                ? null
                                : () {
                                    signatureController.clear();
                                    setModalState(() {});
                                  },
                            child: Text(AppLocalizations.of(context)!.commonClear),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            onPressed: canConfirm
                                ? () async {
                                    setModalState(() => isSubmitting = true);
                                    try {
                                      final bytes =
                                          await signatureController.toPngBytes();
                                      if (bytes == null || bytes.isEmpty) {
                                        throw Exception(
                                          AppLocalizations.of(context)!.phaseEmptySignatureError,
                                        );
                                      }
                                      final payload =
                                          'data:image/png;base64,${base64Encode(bytes)}';
                                      await ref
                                          .read(phaseSignatureSubmitProvider
                                              .notifier)
                                          .signPhase(
                                            phaseId: phaseId,
                                            signerName: nameController.text,
                                            signatureData: payload,
                                          );
                                      if (!ctx.mounted || !context.mounted) {
                                        return;
                                      }
                                      Navigator.of(ctx).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            AppLocalizations.of(context)!.phaseSignatureSavedSuccess,
                                          ),
                                          backgroundColor: AppColors.accent,
                                        ),
                                      );
                                    } catch (e) {
                                      if (!ctx.mounted || !context.mounted) {
                                        return;
                                      }
                                      setModalState(() => isSubmitting = false);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(e.toString()),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
                                : null,
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(AppLocalizations.of(context)!.phaseConfirmSignatureAction),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    signatureController.dispose();
    nameController.dispose();
  }

  Future<void> _runAiWalkthrough(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
    AppLocalizations t,
  ) async {
    final audioPath = await showVoiceCommentSheet(context);
    if (audioPath == null || audioPath.isEmpty || !context.mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(t.phaseAiWalkthroughProcessing),
            ),
          ],
        ),
      ),
    );

    try {
      final items = await ref.refresh(aiChecklistProvider(phaseId).future);
      if (!context.mounted) return;
      Navigator.of(context).pop();
      await _showGeneratedChecklist(context, ref, phaseId, items, t);
    } catch (_) {
      if (!context.mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.phaseAiWalkthroughError),
          backgroundColor: AppColors.warning,
        ),
      );
    }
  }

  Future<void> _showGeneratedChecklist(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
    List<AiChecklistItem> items,
    AppLocalizations t,
  ) async {
    final local = items
        .map(
          (e) => AiWalkthroughChecklistItem(
            label: e.label,
            requiresPhoto: e.requiresPhoto,
            checked: true,
          ),
        )
        .toList();
    if (local.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.phaseAiWalkthroughEmpty)),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.phaseAiWalkthroughSheetTitle,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: local.length,
                        itemBuilder: (context, index) {
                          final item = local[index];
                          return CheckboxListTile(
                            value: item.checked,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item.label,
                              softWrap: true,
                              maxLines: 8,
                            ),
                            subtitle: item.requiresPhoto
                                ? Text(t.phaseAiWalkthroughRequiresPhoto)
                                : null,
                            onChanged: (value) => setModalState(
                              () {
                                local[index] = AiWalkthroughChecklistItem(
                                  label: item.label,
                                  requiresPhoto: item.requiresPhoto,
                                  checked: value ?? false,
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: Text(t.phaseAiWalkthroughDiscard),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              ref
                                  .read(evidenceDraftProvider(phaseId).notifier)
                                  .setAiWalkthroughChecklist(local);
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(t.phaseAiWalkthroughSaved),
                                ),
                              );
                            },
                            child: Text(t.phaseAiWalkthroughSave),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAddContentSheet(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
    AppLocalizations t,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.phaseAddContentTitle,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.phaseAddContentSubtitle,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(LucideIcons.camera),
                title: Text(t.phaseCaptureMediaAction),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await _showCaptureTypeSheet(context, ref, phaseId, t);
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.images),
                title: Text(t.phaseGalleryMultiSelectAction),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await _pickMultipleFromGallery(context, ref, phaseId, t);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFromCamera(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
    AppLocalizations t, {
    required bool video,
  }) async {
    try {
      final XFile? file = video
          ? await openNativeCameraVideo(context)
          : await openNativeCameraPhoto(context);
      if (file == null) return;
      if (!context.mounted) return;
      _addFileToDraft(ref, phaseId, file.path);
      if (!video) {
        await _captureGpsForPhoto(ref, phaseId);
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.uploadError(e.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _showCaptureTypeSheet(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
    AppLocalizations t,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: Text(t.uploadTakePhoto),
              onTap: () async {
                Navigator.of(ctx).pop();
                await _pickFromCamera(context, ref, phaseId, t, video: false);
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.video),
              title: Text(t.uploadRecordVideo),
              onTap: () async {
                Navigator.of(ctx).pop();
                await _pickFromCamera(context, ref, phaseId, t, video: true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMultipleFromGallery(
    BuildContext context,
    WidgetRef ref,
    String phaseId,
    AppLocalizations t,
  ) async {
    try {
      final picker = ImagePicker();
      final files = await picker.pickMultipleMedia();
      if (files.isEmpty) return;
      var imageCount = 0;
      var videoCount = 0;
      for (final f in files) {
        final mime = _guessMediaMimeType(f.path);
        if (mime.startsWith('video/')) {
          videoCount++;
        } else {
          imageCount++;
        }
        _addFileToDraft(ref, phaseId, f.path);
      }
      if (imageCount > 0) await _captureGpsForPhoto(ref, phaseId);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.phaseQueueUpdated(files.length, imageCount, videoCount),
          ),
          backgroundColor: AppColors.accent,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.uploadError(e.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _addFileToDraft(WidgetRef ref, String phaseId, String path) {
    final mime = _guessMediaMimeType(path);
    if (mime.startsWith('video/')) {
      ref.read(evidenceDraftProvider(phaseId).notifier).setVideo(
            path: path,
            mimeType: mime,
          );
      return;
    }
    ref.read(evidenceDraftProvider(phaseId).notifier).setPhoto(
          path: path,
          mimeType: mime,
        );
  }

  Future<void> _captureGpsForPhoto(
    WidgetRef ref,
    String phaseId,
  ) async {
    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) return;
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );
      ref.read(evidenceDraftProvider(phaseId).notifier).setGps(
            EvidenceGpsData(
              latitude: pos.latitude,
              longitude: pos.longitude,
              gpsAccuracy: pos.accuracy,
              capturedAt: DateTime.now(),
            ),
          );
    } catch (_) {
      // GPS não bloqueia o fluxo.
    }
  }

  String _guessMediaMimeType(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.mp4')) return 'video/mp4';
    if (p.endsWith('.mov')) return 'video/quicktime';
    if (p.endsWith('.m4v')) return 'video/mp4';
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    if (p.endsWith('.heic') || p.endsWith('.heif')) return 'image/jpeg';
    return 'image/jpeg';
  }

  String _phaseLabel(AppLocalizations t, String status) {
    switch (status) {
      case 'in_progress':
        return t.phaseStatusInProgress;
      case 'completed':
        return t.phaseStatusValidated;
      default:
        return t.phaseStatusPending;
    }
  }
}

class _LocalMediaThumb extends StatelessWidget {
  const _LocalMediaThumb({
    required this.filePath,
    required this.isVideo,
    required this.onRemove,
  });

  final String filePath;
  final bool isVideo;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final file = File(filePath);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        children: [
          Container(
            width: 88,
            height: 88,
            color: AppColors.surface2,
            child: isVideo
                ? const Center(
                    child: Icon(
                      LucideIcons.video,
                      color: AppColors.textSecondary,
                    ),
                  )
                : Image.file(
                    file,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(
                        LucideIcons.imageOff,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Icon(
                  LucideIcons.trash2,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: checked
              ? AppColors.accent.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: checked
                ? AppColors.accent.withValues(alpha: 0.3)
                : AppColors.divider,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                checked ? LucideIcons.checkSquare : LucideIcons.square,
                color: checked ? AppColors.accent : AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color:
                      checked ? AppColors.textPrimary : AppColors.textSecondary,
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: checked ? FontWeight.w500 : FontWeight.w400,
                  height: 1.35,
                ),
                softWrap: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoActivePhaseScreen extends StatelessWidget {
  const _NoActivePhaseScreen();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      body: OxEmptyState(
        icon: LucideIcons.zap,
        title: t.phaseNoActiveTitle,
        subtitle: t.phaseNoActiveSubtitle,
      ),
    );
  }
}

class _SubmitConfirmDialog extends StatelessWidget {
  const _SubmitConfirmDialog();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        t.phaseSubmitDialogTitle,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        t.phaseSubmitDialogContent,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontFamily: 'Inter',
          fontSize: 14,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(t.commonCancel,
              style: const TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.primary,
          ),
          child: Text(t.dialogSend,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
