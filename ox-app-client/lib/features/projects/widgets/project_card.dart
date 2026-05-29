import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/widgets/ox_badge.dart';
import '../../../core/widgets/ox_cached_network_image.dart';
import '../../phases/phase_provider.dart';
import '../project_provider.dart';
import '../worker_visible_labels.dart';
import '../../../l10n/app_localizations.dart';

String _statusLabel(BuildContext context, String status) {
  final l = AppLocalizations.of(context)!;
  switch (status) {
    case 'draft': return l.statusDraft;
    case 'matched': return l.statusMatched;
    case 'contract_signed': return l.statusContractSigned;
    case 'active_escrow': return l.statusActiveEscrow;
    case 'in_execution': return l.statusInExecution;
    case 'closing': return l.statusClosing;
    case 'closed': return l.statusClosed;
    case 'rejected': return l.statusRejected;
    default: return l.statusAwaitingMatch;
  }
}

class ProjectCard extends StatelessWidget {
  const ProjectCard({super.key, required this.project});

  final ProjectModel project;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final coverEvidence = _firstCoverEvidence(project);
    final completedPhases = project.validatedPhases;
    final totalPhases = project.phases.length;
    final progress =
        totalPhases == 0 ? 0.0 : completedPhases / totalPhases;

    return GestureDetector(
      onTap: () => context.push('/projects/${project.id}'),
      child: Container(
        height: 216,
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.borderDefault),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              // ── Image section ──────────────────────────────────────────────
              SizedBox(
                height: 110,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (coverEvidence != null)
                      OxCachedNetworkImage(
                        imageUrl: coverEvidence.url,
                        fit: BoxFit.cover,
                        placeholderBorderRadius: 0,
                        errorWidget: (_, __, ___) => Container(
                          color: colors.bgSubtle,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.image_outlined,
                            color: colors.textMuted,
                            size: 32,
                          ),
                        ),
                      )
                    else
                      Container(
                        color: colors.bgSubtle,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.image_outlined,
                          color: colors.textMuted,
                          size: 32,
                        ),
                      ),
                    // Gradient fading image into card background
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            colors.bgElevated,
                          ],
                          stops: const [0.45, 1.0],
                        ),
                      ),
                    ),
                    if (project.workerVisibleLabelIds.isNotEmpty)
                      Positioned(
                        top: 10,
                        left: 12,
                        child: WorkerVisibleLabelsChips(
                          labelIds: project.workerVisibleLabelIds,
                          compact: true,
                        ),
                      ),
                  ],
                ),
              ),

              // ── Content section ────────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title + badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              project.title,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Inter',
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          OxBadge(
                            label: _statusLabel(context, project.status),
                            status: projectStatusToBadge(project.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Worker + budget row
                      Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: colors.primaryDim,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              project.workerName ?? '',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '€ ${project.budget.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 12,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),

                      // Progress bar + label
                      if (totalPhases > 0) ...[
                        const SizedBox(height: 8),
                        LinearPercentIndicator(
                          padding: EdgeInsets.zero,
                          lineHeight: 5,
                          percent: progress.clamp(0.0, 1.0),
                          backgroundColor: colors.bgSubtle,
                          progressColor: colors.emeraldAccent,
                          barRadius: const Radius.circular(4),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.checkCircle2,
                              size: 11,
                              color: colors.emeraldAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l.projectCardPhase(completedPhases, totalPhases),
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 11,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
