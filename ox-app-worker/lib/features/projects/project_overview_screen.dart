import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/api/api_endpoints.dart';
import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/video_evidence_thumb.dart';
import '../../core/widgets/ox_cached_network_image.dart';
import '../../core/widgets/ox_loading.dart';
import '../../l10n/app_localizations.dart';
import '../camera/camera_screen.dart';
import '../execution/execution_provider.dart';
import '../jobs/job_documents_provider.dart';
import '../jobs/jobs_provider.dart';
import 'project_labels_store.dart';
import 'project_upload_progress_bar.dart';

String _phaseChecklistLabelForTodos(AppLocalizations t, String key) {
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

class ProjectOverviewScreen extends ConsumerStatefulWidget {
  const ProjectOverviewScreen({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectOverviewScreen> createState() =>
      _ProjectOverviewScreenState();
}

class _ProjectOverviewScreenState extends ConsumerState<ProjectOverviewScreen> {
  bool _phasePickerExpanded = false;
  String? _selectedCapturePhaseId;

  String _defaultCapturePhaseId(JobModel job) {
    final eligible = job.phases
        .where((p) => p.status == 'in_progress' || p.status == 'pending')
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    if (eligible.isEmpty) {
      return job.phases.isNotEmpty ? job.phases.first.id : '';
    }
    final active = eligible.where((p) => p.status == 'in_progress').toList();
    return active.isNotEmpty ? active.first.id : eligible.first.id;
  }

  String _resolvedCapturePhaseId(JobModel job) {
    final ids = job.phases.map((p) => p.id).toSet();
    if (_selectedCapturePhaseId != null &&
        ids.contains(_selectedCapturePhaseId)) {
      return _selectedCapturePhaseId!;
    }
    return _defaultCapturePhaseId(job);
  }

  void _openCamera() {
    final job = ref.read(jobDetailProvider(widget.projectId)).valueOrNull;
    if (job == null) return;
    if (job.phases.isNotEmpty) {
      final phaseId = _resolvedCapturePhaseId(job);
      context.push(
        '/camera/session',
        extra: CameraSessionArgs(projectId: widget.projectId, phaseId: phaseId),
      );
    } else {
      context.push('/camera/session', extra: widget.projectId);
    }
  }

  String _phaseStatusShort(AppLocalizations t, String status) {
    switch (status) {
      case 'completed':
        return t.phaseStatusValidated;
      case 'in_progress':
        return t.phaseStatusInProgress;
      default:
        return t.phaseStatusPending;
    }
  }

  String _todosSubtitleProject(
      AsyncValue<List<ProjectChecklistItemModel>> async) {
    return async.when(
      data: (items) {
        final total = items.length;
        final remaining = items.where((i) => !i.done).length;
        if (total == 0) return 'Nenhum item';
        if (remaining == 0) return '$total concluídos';
        return '$remaining de $total restantes';
      },
      loading: () => '...',
      error: (_, __) => '—',
    );
  }

  String _todosSubtitleForJob(
    JobModel job,
    AsyncValue<List<ProjectChecklistItemModel>> projectChecklistAsync,
    AsyncValue<PhaseExecutionModel?> phaseExecAsync,
    Map<String, bool> phaseChecklist,
  ) {
    if (job.phases.isEmpty) {
      return _todosSubtitleProject(projectChecklistAsync);
    }
    return phaseExecAsync.when(
      data: (phase) {
        final keys = phase != null && phase.checklistItems.isNotEmpty
            ? phase.checklistItems.map((e) => e.key).toList()
            : List<String>.from(kPhaseChecklistKeys);
        final total = keys.length;
        if (total == 0) return 'Nenhum item';
        final doneCount = keys.where((k) => phaseChecklist[k] == true).length;
        final remaining = total - doneCount;
        if (remaining == 0) return '$total concluídos';
        return '$remaining de $total restantes';
      },
      loading: () => '...',
      error: (_, __) => '—',
    );
  }

  Future<void> _openTodosSheet(BuildContext context, JobModel job) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => job.phases.isNotEmpty
          ? _PhaseTodosSheet(phaseId: _resolvedCapturePhaseId(job))
          : _ProjectTodosSheet(projectId: widget.projectId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final jobAsync = ref.watch(jobDetailProvider(widget.projectId));
    final docsAsync = ref.watch(projectDocumentsProvider(widget.projectId));
    final evidencesAsync =
        ref.watch(projectDirectEvidencesProvider(widget.projectId));
    final checklistAsync =
        ref.watch(projectChecklistProvider(widget.projectId));

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        backgroundColor: AppColors.appBackground,
        elevation: 0,
        leading: IconButton(
          icon:
              const Icon(LucideIcons.x, color: AppColors.textPrimary, size: 22),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        actions: [
          IconButton(
            icon:
                const Icon(LucideIcons.share2, color: AppColors.textSecondary),
            onPressed: () => _onShare(context),
          ),
          IconButton(
            icon: const Icon(LucideIcons.messageCircle,
                color: AppColors.textSecondary),
            onPressed: () => _onComment(context),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton(
              onPressed: () => _openMenu(context, ref, jobAsync.valueOrNull),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.divider),
                shape: const StadiumBorder(),
                minimumSize: const Size(70, 36),
                foregroundColor: AppColors.textPrimary,
              ),
              child: const Text(
                'Menu',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          ProjectUploadProgressBar(projectId: widget.projectId),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                final jobBefore =
                    ref.read(jobDetailProvider(widget.projectId)).valueOrNull;
                await evictWorkerJobDetailCache(ref, widget.projectId);
                ref.invalidate(jobDetailProvider(widget.projectId));
                ref.invalidate(projectDocumentsProvider(widget.projectId));
                ref.invalidate(projectDirectEvidencesProvider(widget.projectId));
                ref.invalidate(projectChecklistProvider(widget.projectId));
                ref.invalidate(projectOutboxStatusProvider(widget.projectId));
                if (jobBefore != null && jobBefore.phases.isNotEmpty) {
                  ref.invalidate(
                      phaseExecutionProvider(_resolvedCapturePhaseId(jobBefore)));
                }
              },
              child: jobAsync.when(
          loading: () => const _ProjectOverviewSkeleton(),
          error: (e, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 140),
              Center(
                child: Text(
                  UserErrorMessage.from(e, Localizations.localeOf(context)),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
          data: (job) {
            final docsCount =
                docsAsync.maybeWhen(data: (d) => d.length, orElse: () => 0);
            final projectPhotos = evidencesAsync.maybeWhen(
              data: (d) => d,
              orElse: () => const <ProjectEvidenceModel>[],
            );
            final sortedPhasesForUi = [...job.phases]
              ..sort((a, b) => a.order.compareTo(b.order));
            final resolvedCaptureId = _resolvedCapturePhaseId(job);

            final AsyncValue<PhaseExecutionModel?> phaseExecAsync =
                job.phases.isNotEmpty
                    ? ref.watch(phaseExecutionProvider(resolvedCaptureId))
                    : const AsyncData<PhaseExecutionModel?>(null);

            final phaseChecklist = job.phases.isNotEmpty
                ? ref.watch(checklistProvider(resolvedCaptureId))
                : const <String, bool>{};

            if (job.phases.isNotEmpty) {
              phaseExecAsync.whenData((phase) {
                if (phase != null) {
                  final keys = phase.checklistItems.isNotEmpty
                      ? phase.checklistItems.map((e) => e.key).toList()
                      : List<String>.from(kPhaseChecklistKeys);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!context.mounted) return;
                    ref
                        .read(checklistProvider(resolvedCaptureId).notifier)
                        .syncKeys(keys);
                  });
                }
              });
            }

            final phaseEvidences = job.phases.isNotEmpty
                ? phaseExecAsync.maybeWhen(
                    data: (p) => p?.evidences ?? const <EvidenceModel>[],
                    orElse: () => const <EvidenceModel>[],
                  )
                : const <EvidenceModel>[];
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              children: [
                _ProjectHeader(
                  job: job,
                  selectedLabels: job.workerVisibleLabelIds,
                  onLabelTap: () => _openLabels(context, ref, job),
                ),
                const SizedBox(height: 14),
                _PromoCard(subtitle: t.homeHeaderSubtitle),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: LucideIcons.checkCircle2,
                        iconColor: AppColors.info,
                        title: 'To-Dos',
                        subtitle: _todosSubtitleForJob(
                          job,
                          checklistAsync,
                          phaseExecAsync,
                          phaseChecklist,
                        ),
                        onTap: () => _openTodosSheet(context, job),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: LucideIcons.fileText,
                        iconColor: const Color(0xFFB044D7),
                        title: 'Documents',
                        subtitle: '$docsCount Total',
                      ),
                    ),
                  ],
                ),
                if (job.phases.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final cap = job.phases.firstWhere(
                        (p) => p.id == _resolvedCapturePhaseId(job),
                        orElse: () => job.phases.first,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Material(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(
                                () => _phasePickerExpanded =
                                    !_phasePickerExpanded,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 1),
                                      child: Icon(
                                        LucideIcons.camera,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        t.phaseOrderAndName(cap.order, cap.name),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          fontFamily: 'Inter',
                                        ),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 1),
                                      child: Icon(
                                        _phasePickerExpanded
                                            ? Icons.keyboard_arrow_up
                                            : Icons.keyboard_arrow_down,
                                        size: 22,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeInOut,
                            child: _phasePickerExpanded
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const SizedBox(height: 12),
                                      Text(
                                        t.projectOverviewSelectPhaseForMedia,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      ...sortedPhasesForUi.map((phase) {
                                        final selected =
                                            phase.id == resolvedCaptureId;
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                              bottom: 10),
                                          child: Material(
                                            color: selected
                                                ? AppColors.primaryLight
                                                : AppColors.surface,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              onTap: () => setState(() {
                                                _selectedCapturePhaseId =
                                                    phase.id;
                                                _phasePickerExpanded = false;
                                              }),
                                              child: Container(
                                                width: double.infinity,
                                                padding:
                                                    const EdgeInsets.all(14),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: selected
                                                        ? AppColors.primary
                                                            .withValues(
                                                                alpha: 0.35)
                                                        : AppColors.divider,
                                                    width: selected ? 1.5 : 1,
                                                  ),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  top: 2),
                                                          child: Icon(
                                                            selected
                                                                ? LucideIcons
                                                                    .checkCircle2
                                                                : LucideIcons
                                                                    .circle,
                                                            size: 22,
                                                            color: selected
                                                                ? AppColors
                                                                    .primary
                                                                : AppColors
                                                                    .textTertiary,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 12),
                                                        Expanded(
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Text(
                                                                t.phaseOrderAndName(
                                                                    phase.order,
                                                                    phase.name),
                                                                style:
                                                                    const TextStyle(
                                                                  color: AppColors
                                                                      .textPrimary,
                                                                  fontSize: 15,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  fontFamily:
                                                                      'Inter',
                                                                ),
                                                                maxLines: 3,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                              ),
                                                              const SizedBox(
                                                                  height: 4),
                                                              Text(
                                                                _phaseStatusShort(
                                                                    t,
                                                                    phase
                                                                        .status),
                                                                style:
                                                                    TextStyle(
                                                                  color: phase.status ==
                                                                          'in_progress'
                                                                      ? AppColors
                                                                          .primary
                                                                      : AppColors
                                                                          .textSecondary,
                                                                  fontSize: 12,
                                                                  fontWeight: phase.status ==
                                                                          'in_progress'
                                                                      ? FontWeight
                                                                          .w600
                                                                      : FontWeight
                                                                          .w400,
                                                                  fontFamily:
                                                                      'Inter',
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  job.phases.isEmpty
                      ? t.projectOverviewMediaSection(projectPhotos.length)
                      : t.projectOverviewMediaSection(phaseEvidences.length),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 12),
                if (job.phases.isEmpty
                    ? projectPhotos.isEmpty
                    : phaseEvidences.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Center(
                      child: Text(
                        t.projectOverviewMediaEmpty,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 96,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: job.phases.isEmpty
                          ? projectPhotos.length
                          : phaseEvidences.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        if (job.phases.isEmpty) {
                          final item = projectPhotos[i];
                          return GestureDetector(
                            onTap: () {
                              final q = <String, String>{
                                'url': item.url,
                                'type': item.type,
                                'projectId': widget.projectId,
                              };
                              if (item.latitude != null) {
                                q['lat'] = item.latitude!.toString();
                              }
                              if (item.longitude != null) {
                                q['lng'] = item.longitude!.toString();
                              }
                              context.push(
                                Uri(
                                  path: '/execution/evidence/${item.id}',
                                  queryParameters: q,
                                ).toString(),
                              );
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 96,
                                child: item.type.startsWith('video/')
                                    ? VideoEvidenceThumb(
                                        videoUrl: ApiEndpoints.resolvePublicMediaUrl(
                                            item.url),
                                        width: 96,
                                        height: 96,
                                        borderRadius: 12,
                                      )
                                    : OxCachedNetworkImage(
                                        imageUrl: item.url,
                                        width: 96,
                                        height: 96,
                                        fit: BoxFit.cover,
                                        placeholderBorderRadius: 12,
                                        errorWidget: (_, __, ___) => Container(
                                          color: AppColors.surface2,
                                          child: const Icon(
                                              LucideIcons.imageOff),
                                        ),
                                      ),
                              ),
                            ),
                          );
                        }
                        final item = phaseEvidences[i];
                        final isVideo = item.isVideo || item.type.startsWith('video/');
                        return GestureDetector(
                          onTap: () {
                            // Sem projectId: comentários usam GET /phase-evidence/:id/comments
                            // (UUID em PhaseEvidence). Com projectId o app chamaria a API de
                            // ProjectEvidence e devolvia 404.
                            final q = <String, String>{
                              'url': item.url,
                              'type': item.type,
                            };
                            if (item.latitude != null) {
                              q['lat'] = item.latitude!.toString();
                            }
                            if (item.longitude != null) {
                              q['lng'] = item.longitude!.toString();
                            }
                            context.push(
                              Uri(
                                path: '/execution/evidence/${item.id}',
                                queryParameters: q,
                              ).toString(),
                            );
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 96,
                              child: isVideo
                                  ? VideoEvidenceThumb(
                                      videoUrl: ApiEndpoints.resolvePublicMediaUrl(
                                          item.url),
                                      width: 96,
                                      height: 96,
                                      borderRadius: 12,
                                    )
                                  : OxCachedNetworkImage(
                                      imageUrl: item.url,
                                      width: 96,
                                      height: 96,
                                      fit: BoxFit.cover,
                                      placeholderBorderRadius: 12,
                                      errorWidget: (_, __, ___) => Container(
                                        color: AppColors.surface2,
                                        child: const Icon(LucideIcons.imageOff),
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
      ),
        ),
      ],
    ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: GestureDetector(
        onTap: _openCamera,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            LucideIcons.camera,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  String _executionRoute(JobModel job) {
    final eligible = job.phases
        .where((p) => p.status == 'in_progress' || p.status == 'pending')
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    if (eligible.isNotEmpty) {
      final active = eligible.where((p) => p.status == 'in_progress').toList();
      final selected = active.isNotEmpty ? active.first : eligible.first;
      return '/execution/${selected.id}';
    }
    return '/execution/project/${job.id}';
  }

  Future<void> _onShare(BuildContext context) async {
    final shareLink = 'oxfield://project/${widget.projectId}';
    await Clipboard.setData(ClipboardData(text: shareLink));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link do projeto copiado para a area de transferencia.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _onComment(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _WorkerProjectCommentSheet(
        parentContext: context,
      ),
    );
  }

  Future<void> _openMenu(
    BuildContext context,
    WidgetRef ref,
    JobModel? job,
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
              leading: const Icon(LucideIcons.refreshCw),
              title: const Text('Atualizar projeto'),
              onTap: () async {
                final j = job;
                await evictWorkerJobDetailCache(ref, widget.projectId);
                ref.invalidate(jobDetailProvider(widget.projectId));
                ref.invalidate(projectDocumentsProvider(widget.projectId));
                ref.invalidate(projectDirectEvidencesProvider(widget.projectId));
                ref.invalidate(projectChecklistProvider(widget.projectId));
                if (j != null && j.phases.isNotEmpty) {
                  ref.invalidate(
                      phaseExecutionProvider(_resolvedCapturePhaseId(j)));
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
            if (job != null)
              ListTile(
                leading: const Icon(LucideIcons.zap),
                title: const Text('Abrir execucao'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  context.push(_executionRoute(job));
                },
              ),
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Abrir camera'),
              onTap: () {
                Navigator.of(ctx).pop();
                _openCamera();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLabels(
    BuildContext context,
    WidgetRef ref,
    JobModel job,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        var selected = List<String>.from(job.workerVisibleLabelIds);
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                      child: Row(
                        children: [
                          const SizedBox(width: 36),
                          const Expanded(
                            child: Text(
                              'Labels',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.x),
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: projectLabelOptions.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (_, i) {
                          final option = projectLabelOptions[i];
                          final isSelected = selected.contains(option.id);
                          return CheckboxListTile(
                            value: isSelected,
                            onChanged: (v) async {
                              if (v == null) return;
                              final next = List<String>.from(selected);
                              if (v) {
                                if (!next.contains(option.id)) {
                                  next.add(option.id);
                                }
                              } else {
                                next.remove(option.id);
                              }
                              setSheetState(() => selected = next);
                              try {
                                await patchProjectWorkerVisibleLabels(
                                  ref,
                                  job.id,
                                  next,
                                );
                              } catch (e, _) {
                                final prev = ref
                                        .read(jobDetailProvider(job.id))
                                        .valueOrNull
                                        ?.workerVisibleLabelIds ??
                                    job.workerVisibleLabelIds;
                                setSheetState(
                                    () => selected = List<String>.from(prev));
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        UserErrorMessage.from(
                                          e,
                                          Localizations.localeOf(ctx),
                                        ),
                                      ),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                }
                              }
                            },
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: option.backgroundColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  option.label,
                                  style: TextStyle(
                                    color: option.textColor,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Inter',
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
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
}

class _PhaseTodosSheet extends ConsumerWidget {
  const _PhaseTodosSheet({required this.phaseId});

  final String phaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final phaseAsync = ref.watch(phaseExecutionProvider(phaseId));
    final checklist = ref.watch(checklistProvider(phaseId));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  const SizedBox(width: 36),
                  const Expanded(
                    child: Text(
                      'To-Dos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: phaseAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    UserErrorMessage.from(
                      e,
                      Localizations.localeOf(context),
                    ),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (phase) {
                  if (phase == null) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Fase não encontrada.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    );
                  }
                  final checklistItems = phase.checklistItems.isNotEmpty
                      ? phase.checklistItems
                      : kPhaseChecklistKeys
                          .map(
                            (key) => PhaseChecklistItemModel(
                              key: key,
                              label: _phaseChecklistLabelForTodos(t, key),
                              requiresPhoto: key == 'photo_doc',
                              order: 0,
                            ),
                          )
                          .toList();
                  if (checklistItems.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Nenhum item no checklist.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView(
                    shrinkWrap: true,
                    children: checklistItems
                        .map(
                          (item) => CheckboxListTile(
                            value: checklist[item.key] ?? false,
                            activeColor: AppColors.primary,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (_) => ref
                                .read(checklistProvider(phaseId).notifier)
                                .toggle(item.key),
                            title: Text(
                              item.requiresPhoto
                                  ? '${item.label} (${t.phaseAiChecklistRequiresPhoto})'
                                  : item.label,
                              style: const TextStyle(fontFamily: 'Inter'),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ProjectTodosSheet extends ConsumerStatefulWidget {
  const _ProjectTodosSheet({required this.projectId});

  final String projectId;

  @override
  ConsumerState<_ProjectTodosSheet> createState() => _ProjectTodosSheetState();
}

class _ProjectTodosSheetState extends ConsumerState<_ProjectTodosSheet> {
  bool _saving = false;

  Future<void> _toggle(
    ProjectChecklistItemModel item,
    List<ProjectChecklistItemModel> list,
  ) async {
    setState(() => _saving = true);
    final updated = list
        .map((e) => e.id == item.id ? e.copyWith(done: !e.done) : e)
        .toList();
    try {
      await ref
          .read(projectChecklistUpdateProvider.notifier)
          .saveChecklist(widget.projectId, updated);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final checklistAsync =
        ref.watch(projectChecklistProvider(widget.projectId));
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  const SizedBox(width: 36),
                  const Expanded(
                    child: Text(
                      'To-Dos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: checklistAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    UserErrorMessage.from(
                      e,
                      Localizations.localeOf(context),
                    ),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Nenhum item no checklist ainda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView(
                    shrinkWrap: true,
                    children: items
                        .map(
                          (item) => CheckboxListTile(
                            value: item.done,
                            activeColor: AppColors.primary,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: _saving
                                ? null
                                : (_) => _toggle(item, items),
                            title: Text(
                              item.requiresPhoto
                                  ? '${item.label} (${t.phaseAiChecklistRequiresPhoto})'
                                  : item.label,
                              style: const TextStyle(fontFamily: 'Inter'),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet owns its [TextEditingController] so disposal happens after the
/// route unmounts — disposing immediately after [showModalBottomSheet] returns
/// can trigger framework assertions (`_dependents.isEmpty`).
class _WorkerProjectCommentSheet extends StatefulWidget {
  const _WorkerProjectCommentSheet({required this.parentContext});

  final BuildContext parentContext;

  @override
  State<_WorkerProjectCommentSheet> createState() =>
      _WorkerProjectCommentSheetState();
}

class _WorkerProjectCommentSheetState extends State<_WorkerProjectCommentSheet> {
  late final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _publish() {
    Navigator.of(context).pop();
    if (widget.parentContext.mounted) {
      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        const SnackBar(
          content: Text('Comentario salvo nesta sessao.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Novo comentario',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Escreva uma atualizacao para o cliente',
              filled: true,
              fillColor: AppColors.surface2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _publish,
              child: const Text('Publicar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectHeader extends StatelessWidget {
  const _ProjectHeader({
    required this.job,
    required this.selectedLabels,
    required this.onLabelTap,
  });

  final JobModel job;
  final List<String> selectedLabels;
  final VoidCallback onLabelTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.surface2,
          child: Text(
            job.title.isNotEmpty ? job.title[0].toUpperCase() : 'P',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              fontFamily: 'Inter',
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          job.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 34,
            fontWeight: FontWeight.w700,
            fontFamily: 'Inter',
          ),
        ),
        if (job.location.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            job.location,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              fontFamily: 'Inter',
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _TagChip(label: 'Label', onTap: onLabelTap),
            const _TagChip(label: 'Description'),
            const _TagChip(label: 'Contact'),
          ],
        ),
        if (selectedLabels.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: selectedLabels
                .map(projectLabelById)
                .whereType<ProjectLabelOption>()
                .map(
                  (label) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: label.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      label.label,
                      style: TextStyle(
                        color: label.textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
        ),
        child: Text(
          '+ $label',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Impress your customers',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF212121),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Text(
              'Share an Update',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: inner,
        ),
      );
    }
    return inner;
  }
}

class _ProjectOverviewSkeleton extends StatelessWidget {
  const _ProjectOverviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: const [
        OxShimmerBox(width: 90, height: 90, borderRadius: 45),
        SizedBox(height: 12),
        OxShimmerBox(width: double.infinity, height: 28, borderRadius: 8),
        SizedBox(height: 6),
        OxShimmerBox(width: double.infinity, height: 14, borderRadius: 8),
        SizedBox(height: 16),
        OxShimmerBox(width: double.infinity, height: 126, borderRadius: 12),
      ],
    );
  }
}
