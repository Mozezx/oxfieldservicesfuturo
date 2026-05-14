import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_badge.dart';
import '../../core/widgets/ox_button.dart';
import '../../core/widgets/ox_cached_network_image.dart';
import '../../core/errors/user_error_message.dart';
import '../phases/phase_provider.dart';
import 'project_provider.dart';
import 'recent_work_images_provider.dart';
import 'worker_visible_labels.dart';
import 'gallery_links_provider.dart';
import 'project_gallery_share_section.dart';
import 'project_timeline_provider.dart';
import 'project_timeline_section.dart';
import '../../l10n/app_localizations.dart';

String _normalizeClientPhaseStatus(String status) {
  switch (status) {
    case 'evidence_uploaded':
    case 'under_review':
      return 'in_progress';
    case 'validated':
      return 'completed';
    default:
      return status;
  }
}

String _phaseStatusLabel(BuildContext context, String status) {
  final l = AppLocalizations.of(context)!;
  final s = _normalizeClientPhaseStatus(status);
  switch (s) {
    case 'completed':
      return l.phaseStatusValidated;
    case 'in_progress':
      return l.phaseStatusInProgress;
    default:
      return l.phaseStatusPending;
  }
}

OxBadgeStatus _phaseBadge(String status) {
  final s = _normalizeClientPhaseStatus(status);
  switch (s) {
    case 'completed':
      return OxBadgeStatus.active;
    case 'in_progress':
      return OxBadgeStatus.inProgress;
    default:
      return OxBadgeStatus.neutral;
  }
}

String? _teamSummaryLine(AppLocalizations l, ProjectModel project) {
  final lead = project.leadWorkerName ?? project.workerName;
  final ts = project.teamSize;
  if (ts <= 0 && lead == null) return null;
  final others = ts > 0 ? ts - 1 : 0;
  if (lead != null) {
    if (others <= 0) return l.projectTeamSingleMember(lead);
    return l.projectTeamLeadAndOthers(lead, others);
  }
  if (ts > 0) return l.projectTeamWorkersOnly(ts);
  return null;
}

EvidenceModel? _firstCoverEvidence(ProjectModel project) {
  final candidates = <EvidenceModel>[
    ...project.phases.expand((p) => p.evidences),
    ...project.directEvidences,
  ];
  if (candidates.isEmpty) return null;
  DateTime stamp(EvidenceModel e) =>
      e.uploadedAt ?? e.capturedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  candidates.sort((a, b) => stamp(b).compareTo(stamp(a)));
  for (final e in candidates) {
    if (e.isImage) return e;
  }
  return null;
}

class ProjectDetailScreen extends ConsumerStatefulWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen> {
  String _statusLabel(AppLocalizations l, String status) {
    switch (status) {
      case 'draft': return l.statusDraft;
      case 'in_execution': return l.statusInExecution;
      case 'closed': return l.statusClosed;
      case 'matched': return l.statusMatched;
      case 'contract_signed': return l.statusContractSigned;
      case 'active_escrow': return l.statusActiveEscrow;
      case 'closing': return l.statusClosing;
      case 'rejected': return l.statusRejected;
      default: return l.statusAwaitingMatch;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final projectAsync = ref.watch(projectDetailProvider(widget.projectId));

    return Scaffold(
      body: projectAsync.when(
        loading: () => Center(
            child: CircularProgressIndicator(color: colors.accent)),
        error: (e, _) => Center(
          child: Text(
            UserErrorMessage.from(e, Localizations.localeOf(context)),
            style: TextStyle(color: colors.error),
          ),
        ),
        data: (project) {
          final teamLine = _teamSummaryLine(l, project);
          final coverEvidence = _firstCoverEvidence(project);

          return RefreshIndicator(
            color: colors.accent,
            onRefresh: () async {
              ref.invalidate(projectDetailProvider(widget.projectId));
              ref.invalidate(projectTimelineProvider(widget.projectId));
              ref.invalidate(projectGalleryLinksProvider(widget.projectId));
              ref.invalidate(recentWorkImagesProvider);
              await Future.wait([
                ref.read(projectDetailProvider(widget.projectId).future),
                ref.read(projectTimelineProvider(widget.projectId).future),
              ]);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Hero SliverAppBar
                SliverAppBar(
                  expandedHeight: 220,
                  pinned: true,
                  backgroundColor: colors.navBackground,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  iconTheme: const IconThemeData(color: Colors.white),
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (coverEvidence != null)
                          OxCachedNetworkImage(
                            imageUrl: coverEvidence.url,
                            fit: BoxFit.cover,
                          )
                        else
                          Container(
                            decoration: const BoxDecoration(
                              gradient: AppGradients.accent,
                            ),
                          ),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x33000000),
                                Color(0x00000000),
                                Color(0x99000000),
                              ],
                              stops: [0.0, 0.4, 1.0],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  title: Text(
                    project.title,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Content
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Title + status
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              project.title,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Inter',
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OxBadge(
                            label: _statusLabel(l, project.status),
                            status: projectStatusToBadge(project.status),
                          ),
                        ],
                      ),
                      if (project.workerVisibleLabelIds.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        WorkerVisibleLabelsChips(
                          labelIds: project.workerVisibleLabelIds,
                        ),
                      ],
                      const SizedBox(height: 24),
                      _InfoSection(project: project),
                      if (teamLine != null) ...[
                        const SizedBox(height: 16),
                        _TeamSection(summaryLine: teamLine),
                      ],
                      const SizedBox(height: 24),
                      // Phases section header
                      Row(
                        children: [
                          Icon(
                            LucideIcons.layers,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l.projectDetailPhasesSection,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (project.phases.isEmpty)
                        _EmptyPhasesCard(projectId: project.id)
                      else
                        ...project.phases.map((phase) => _PhaseItem(
                              phase: phase,
                              onTap: () => context.push('/phases/${phase.id}'),
                            )),
                      const SizedBox(height: 24),
                      ProjectTimelineSection(projectId: widget.projectId),
                      const SizedBox(height: 24),
                      if (project.status == 'closed') ...[
                        ProjectGalleryShareSection(projectId: widget.projectId),
                        const SizedBox(height: 24),
                      ],
                      if (project.canRateWorker) ...[
                        _RateWorkerPanel(projectId: widget.projectId),
                        const SizedBox(height: 24),
                      ] else if (project.myRating != null) ...[
                        _RatedWorkerSummary(rating: project.myRating!),
                        const SizedBox(height: 24),
                      ],
                      if (project.needsPayment) ...[
                        _PaymentRequiredBanner(l: l),
                        const SizedBox(height: 24),
                      ],
                      _PaymentSection(project: project),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyPhasesCard extends StatelessWidget {
  const _EmptyPhasesCard({required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.divider),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Este projeto ainda não possui fases.',
            style: TextStyle(
              color: colors.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 16),
          OxButton(
            label: 'Ver galeria e checklist',
            icon: LucideIcons.image,
            onPressed: () => context.push('/phases/project/$projectId'),
          ),
        ],
      ),
    );
  }
}

class _TeamSection extends StatelessWidget {
  const _TeamSection({required this.summaryLine});

  final String summaryLine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return _SectionCard(
      label: l.projectDetailTeamSection,
      icon: LucideIcons.users,
      child: Text(
        summaryLine,
        style: TextStyle(
          color: context.colors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.project});
  final ProjectModel project;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fmt = DateFormat('dd/MM/yyyy');
    return _SectionCard(
      label: l.projectDetailInfoSection,
      icon: LucideIcons.info,
      child: Column(
        children: [
          if (project.workerName != null)
            _InfoRow(
                icon: LucideIcons.user,
                label: l.projectDetailWorker,
                value: project.workerName!),
          _InfoRow(
            icon: LucideIcons.euro,
            label: l.projectDetailBudget,
            value: '€ ${project.budget.toStringAsFixed(2)}',
          ),
          if (project.deadline != null)
            _InfoRow(
              icon: LucideIcons.calendar,
              label: l.projectDetailDeadline,
              value: fmt.format(project.deadline!),
            ),
          _InfoRow(
            icon: LucideIcons.mapPin,
            label: l.projectDetailLocation,
            value: project.location,
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.label,
    required this.icon,
    required this.child,
  });

  final String label;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.divider),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: colors.textSecondary),
              const SizedBox(width: 6),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 15, color: colors.textSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                        fontFamily: 'Inter',
                      ),
                    ),
                    TextSpan(
                      text: value,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
                softWrap: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhaseItem extends StatelessWidget {
  const _PhaseItem({required this.phase, this.onTap});
  final ProjectPhaseModel phase;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final norm = _normalizeClientPhaseStatus(phase.status);
    final isCompleted = norm == 'completed';
    final isActive = norm == 'in_progress';

    final dotColor = isCompleted
        ? colors.emeraldAccent
        : isActive
            ? colors.primaryBlue
            : colors.textMuted;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? colors.primaryBlue.withValues(alpha: 0.35)
                : isCompleted
                    ? colors.emeraldAccent.withValues(alpha: 0.3)
                    : colors.borderDefault,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: isActive ? colors.primaryDim : colors.bgSurface,
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.projectPhaseLabel(phase.order, phase.name),
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(height: 6),
                          OxBadge(
                            label: _phaseStatusLabel(context, phase.status),
                            status: _phaseBadge(phase.status),
                          ),
                          if (phase.assignedWorkerName != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${l.phaseDetailPhaseAssignee}: ${phase.assignedWorkerName}',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
              if (isActive)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 2,
                    color: colors.primaryBlue,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentRequiredBanner extends StatelessWidget {
  const _PaymentRequiredBanner({required this.l});
  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.accentLight,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(LucideIcons.lock, size: 20, color: colors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.projectPaymentRequired,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.projectPaymentRequiredDescription,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 13,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RateWorkerPanel extends ConsumerStatefulWidget {
  const _RateWorkerPanel({required this.projectId});

  final String projectId;

  @override
  ConsumerState<_RateWorkerPanel> createState() => _RateWorkerPanelState();
}

class _RateWorkerPanelState extends ConsumerState<_RateWorkerPanel> {
  int _score = 5;
  final _feedbackCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLocalizations l) async {
    if (_submitting) return;
    final locale = Localizations.localeOf(context);
    setState(() => _submitting = true);
    try {
      await submitProjectRating(
        ref,
        projectId: widget.projectId,
        score: _score,
        feedback: _feedbackCtrl.text,
      );
    } catch (e, _) {
      final msg = UserErrorMessage.from(e, locale);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.projectRateWorkerError(msg))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.star, size: 14, color: colors.textSecondary),
              const SizedBox(width: 6),
              Text(
                l.projectRateWorkerSection.toUpperCase(),
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.projectRateWorkerSubtitle,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(5, (i) {
              final n = i + 1;
              final filled = n <= _score;
              return IconButton(
                onPressed:
                    _submitting ? null : () => setState(() => _score = n),
                icon: Icon(
                  LucideIcons.star,
                  color: filled ? colors.warning : colors.textDisabled,
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _feedbackCtrl,
            maxLines: 3,
            enabled: !_submitting,
            style: TextStyle(
                color: colors.textPrimary, fontFamily: 'Inter', fontSize: 14),
            decoration: InputDecoration(
              labelText: l.projectRateWorkerFeedbackLabel,
              labelStyle:
                  TextStyle(color: colors.textSecondary, fontFamily: 'Inter'),
              filled: true,
              fillColor: colors.surfaceElevated,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          OxButton(
            label: l.projectRateWorkerSubmit,
            icon: LucideIcons.send,
            isLoading: _submitting,
            onPressed: _submitting ? null : () => _submit(l),
          ),
        ],
      ),
    );
  }
}

class _RatedWorkerSummary extends StatelessWidget {
  const _RatedWorkerSummary({required this.rating});

  final ClientRating rating;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.divider),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.star, size: 14, color: colors.textSecondary),
              const SizedBox(width: 6),
              Text(
                l.projectRateWorkerSection.toUpperCase(),
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.projectRateWorkerThanks,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ...List.generate(5, (i) {
                final n = i + 1;
                return Icon(
                  LucideIcons.star,
                  size: 20,
                  color: n <= rating.score ? colors.warning : colors.textDisabled,
                );
              }),
              const SizedBox(width: 8),
              Text(
                l.projectRateWorkerYourScore(rating.score),
                style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 13,
                    fontFamily: 'Inter'),
              ),
            ],
          ),
          if (rating.feedback != null && rating.feedback!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              rating.feedback!.trim(),
              style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 14,
                  fontFamily: 'Inter'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.project});
  final ProjectModel project;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final validatedAmount = project.phases
        .where((p) => p.status == 'completed')
        .fold(0.0, (sum, p) => sum + p.amount);

    return _SectionCard(
      label: l.projectDetailPaymentSection,
      icon: LucideIcons.creditCard,
      child: Column(
        children: [
          _InfoRow(
            icon: LucideIcons.lock,
            label: l.projectEscrowLabel,
            value: l.projectEscrowValue(project.budget.toStringAsFixed(2)),
          ),
          _InfoRow(
            icon: LucideIcons.checkCircle2,
            label: l.projectReleasedLabel,
            value: '€ ${validatedAmount.toStringAsFixed(2)}',
            isLast: true,
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {},
            child: Row(
              children: [
                Text(
                  l.projectViewFinancials,
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  LucideIcons.arrowRight,
                  size: 14,
                  color: colors.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
