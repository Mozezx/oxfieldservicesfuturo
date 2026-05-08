import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_loading.dart';
import '../../l10n/app_localizations.dart';
import '../camera/camera_screen.dart';
import '../execution/execution_provider.dart';
import '../jobs/job_documents_provider.dart';
import '../jobs/jobs_provider.dart';
import 'project_labels_store.dart';

class ProjectOverviewScreen extends ConsumerStatefulWidget {
  const ProjectOverviewScreen({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectOverviewScreen> createState() =>
      _ProjectOverviewScreenState();
}

class _ProjectOverviewScreenState extends ConsumerState<ProjectOverviewScreen> {
  int _segmentIndex = 0;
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final jobAsync = ref.watch(jobDetailProvider(widget.projectId));
    final docsAsync = ref.watch(projectDocumentsProvider(widget.projectId));
    final evidencesAsync =
        ref.watch(projectDirectEvidencesProvider(widget.projectId));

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
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await evictWorkerJobDetailCache(ref, widget.projectId);
          ref.invalidate(jobDetailProvider(widget.projectId));
          ref.invalidate(projectDocumentsProvider(widget.projectId));
          ref.invalidate(projectDirectEvidencesProvider(widget.projectId));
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
            final photos = evidencesAsync.maybeWhen(
              data: (d) => d,
              orElse: () => const <ProjectEvidenceModel>[],
            );
            final sortedPhasesForUi = [...job.phases]
              ..sort((a, b) => a.order.compareTo(b.order));
            final resolvedCaptureId = _resolvedCapturePhaseId(job);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              children: [
                _ProjectHeader(
                  job: job,
                  selectedLabels: job.workerVisibleLabelIds,
                  onLabelTap: () => _openLabels(context, ref, job),
                ),
                if (job.phases.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment<int>(
                        value: 0,
                        label: Text(t.projectOverviewTabProject),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        label: Text(t.jobTabPhases),
                      ),
                    ],
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                    ),
                    selected: {_segmentIndex},
                    onSelectionChanged: (s) {
                      setState(() => _segmentIndex = s.first);
                    },
                  ),
                ],
                if (job.phases.isEmpty || _segmentIndex == 0) ...[
                  const SizedBox(height: 14),
                  _PromoCard(subtitle: t.homeHeaderSubtitle),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: _StatCard(
                          icon: LucideIcons.checkCircle2,
                          iconColor: AppColors.info,
                          title: 'To-Dos',
                          subtitle: '0 Remaining',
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
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  AppColors.primary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(LucideIcons.camera,
                                    size: 18, color: AppColors.primary),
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
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Photos (${photos.length})',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (photos.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: const Center(
                        child: Text(
                          'No photos yet',
                          style: TextStyle(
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
                        itemCount: photos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final item = photos[i];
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
                                    ? Container(
                                        color: AppColors.surface2,
                                        child: const Icon(
                                          LucideIcons.playCircle,
                                          color: AppColors.textSecondary,
                                        ),
                                      )
                                    : CachedNetworkImage(
                                        imageUrl: item.url,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => Container(
                                          color: AppColors.surface2,
                                          child:
                                              const Icon(LucideIcons.imageOff),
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
                if (job.phases.isNotEmpty && _segmentIndex == 1) ...[
                  const SizedBox(height: 16),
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
                      final selected = phase.id == resolvedCaptureId;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: selected
                              ? AppColors.primaryLight
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(
                              () => _selectedCapturePhaseId = phase.id,
                            ),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                          .withValues(alpha: 0.35)
                                      : AppColors.divider,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Icon(
                                          selected
                                              ? LucideIcons.checkCircle2
                                              : LucideIcons.circle,
                                          size: 22,
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.textTertiary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t.phaseOrderAndName(
                                                  phase.order, phase.name),
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                fontFamily: 'Inter',
                                              ),
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _phaseStatusShort(
                                                  t, phase.status),
                                              style: TextStyle(
                                                color: phase.status ==
                                                        'in_progress'
                                                    ? AppColors.primary
                                                    : AppColors.textSecondary,
                                                fontSize: 12,
                                                fontWeight:
                                                    phase.status ==
                                                            'in_progress'
                                                        ? FontWeight.w600
                                                        : FontWeight.w400,
                                                fontFamily: 'Inter',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (job.isExecuting &&
                                      (phase.status == 'pending' ||
                                          phase.status ==
                                              'in_progress')) ...[
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => context.push(
                                          '/execution/${phase.id}',
                                        ),
                                        child: Text(t.jobContinueExecution),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 80),
                ],
              ],
            );
          },
        ),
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
                await evictWorkerJobDetailCache(ref, widget.projectId);
                ref.invalidate(jobDetailProvider(widget.projectId));
                ref.invalidate(projectDocumentsProvider(widget.projectId));
                ref.invalidate(projectDirectEvidencesProvider(widget.projectId));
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
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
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
