import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ox_badge.dart';
import '../../phases/evidence_media.dart';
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
    final coverEvidence = _firstCoverEvidence(project);
    final progress = project.phases.isEmpty
        ? 0.0
        : project.validatedPhases / project.phases.length;

    return GestureDetector(
      onTap: () => context.push('/projects/${project.id}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 212,
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.divider),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (coverEvidence != null)
                EvidenceThumbnail(evidence: coverEvidence)
              else
                Container(
                  color: AppColors.surface2,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.image_outlined,
                    color: AppColors.textDisabled,
                    size: 30,
                  ),
                ),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x66000000),
                      Color(0x11000000),
                      Color(0xB3000000),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            project.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 2,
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
                    if (project.workerVisibleLabelIds.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      WorkerVisibleLabelsChips(
                        labelIds: project.workerVisibleLabelIds,
                        compact: true,
                      ),
                    ],
                    const Spacer(),
                    if (project.phases.isNotEmpty) ...[
                      LinearPercentIndicator(
                        padding: EdgeInsets.zero,
                        lineHeight: 6,
                        percent: progress.clamp(0.0, 1.0),
                        backgroundColor: Colors.white24,
                        progressColor: AppColors.accent,
                        barRadius: const Radius.circular(4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l.projectCardPhase(project.validatedPhases, project.phases.length),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      '€ ${project.budget.toStringAsFixed(0)}'
                      '${project.deadline != null ? ' · ${project.deadline!.difference(DateTime.now()).inDays} dias' : ''}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mais recente primeiro; prefere imagem, senão vídeo (EvidenceThumbnail trata ambos).
EvidenceModel? _firstCoverEvidence(ProjectModel project) {
  final candidates = <EvidenceModel>[
    ...project.phases.expand((p) => p.evidences),
    ...project.directEvidences,
  ];
  if (candidates.isEmpty) return null;

  DateTime stamp(EvidenceModel e) =>
      e.uploadedAt ??
      e.capturedAt ??
      DateTime.fromMillisecondsSinceEpoch(0);

  candidates.sort((a, b) => stamp(b).compareTo(stamp(a)));

  for (final e in candidates) {
    if (e.isImage) return e;
  }
  for (final e in candidates) {
    if (e.isVideo) return e;
  }
  return null;
}
