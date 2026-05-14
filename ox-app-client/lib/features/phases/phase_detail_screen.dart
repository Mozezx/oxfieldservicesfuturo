import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_badge.dart';
import '../../l10n/app_localizations.dart';
import '../projects/project_provider.dart';
import 'phase_provider.dart';
import 'project_gallery_widget.dart';

class PhaseDetailScreen extends ConsumerWidget {
  const PhaseDetailScreen({
    super.key,
    this.phaseId,
    this.projectId,
  }) : assert(
          phaseId != null || projectId != null,
          'phaseId or projectId must be informed',
        );

  final String? phaseId;
  final String? projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (projectId != null && phaseId == null) {
      return _ProjectWithoutPhasesDetail(projectId: projectId!);
    }
    final phaseAsync = ref.watch(phaseDetailProvider(phaseId!));

    return Scaffold(
      body: phaseAsync.when(
        loading: () => Center(
            child: CircularProgressIndicator(color: context.colors.accent)),
        error: (e, _) => Center(
          child: Text('Erro: $e',
              style: TextStyle(color: context.colors.error)),
        ),
        data: (phase) {
          final l = AppLocalizations.of(context)!;
          final colors = context.colors;
          final normStatus = _normalizePhaseStatus(phase.status);
          return RefreshIndicator(
            color: colors.accent,
            onRefresh: () async =>
                ref.invalidate(phaseDetailProvider(phaseId!)),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: colors.bgBase,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  iconTheme: IconThemeData(color: colors.textPrimary),
                  title: Text(
                    'Fase ${phase.order} — ${phase.name}',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 96),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Badge + amount
                      Row(children: [
                        OxBadge(
                          label: _phaseStatusLabel(normStatus),
                          status: _phaseBadge(normStatus),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '€ ${phase.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: colors.emeraldAccent,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ]),
                      // Worker card
                      if (phase.assignedWorkerName != null) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.bgSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.borderDefault),
                          ),
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: colors.primaryDim,
                                    backgroundImage: phase.assignedWorkerAvatarUrl != null
                                        ? NetworkImage(phase.assignedWorkerAvatarUrl!)
                                        : null,
                                    child: phase.assignedWorkerAvatarUrl == null
                                        ? Text(
                                            phase.assignedWorkerName!.isNotEmpty
                                                ? phase.assignedWorkerName![0].toUpperCase()
                                                : '?',
                                            style: TextStyle(
                                              color: colors.primaryBlue,
                                              fontWeight: FontWeight.w700,
                                              fontFamily: 'Inter',
                                            ),
                                          )
                                        : null,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: colors.emeraldAccent,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: colors.bgSurface,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.phaseDetailResponsibleTitle.toUpperCase(),
                                    style: TextStyle(
                                      color: colors.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.8,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    phase.assignedWorkerName!,
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      ProjectGalleryWidget(
                        projectId: phase.projectId,
                        phases: [
                          ProjectPhaseGalleryInput(
                            id: phase.id,
                            name: phase.name,
                            order: phase.order,
                            evidences: phase.evidences,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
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

  String _normalizePhaseStatus(String status) {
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

  String _phaseStatusLabel(String status) {
    switch (status) {
      case 'completed':
        return 'Concluída';
      case 'in_progress':
        return 'Em andamento';
      default:
        return 'Pendente';
    }
  }

  OxBadgeStatus _phaseBadge(String status) {
    switch (status) {
      case 'completed':
        return OxBadgeStatus.active;
      case 'in_progress':
        return OxBadgeStatus.inProgress;
      default:
        return OxBadgeStatus.neutral;
    }
  }
}

class _ProjectWithoutPhasesDetail extends ConsumerWidget {
  const _ProjectWithoutPhasesDetail({required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final projectAsync = ref.watch(projectDetailProvider(projectId));
    final checklistAsync = ref.watch(projectChecklistProvider(projectId));

    return Scaffold(
      appBar: const OxAppBar(title: 'Detalhes do Projeto'),
      body: projectAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: colors.accent),
        ),
        error: (e, _) => Center(
          child: Text(
            'Erro: $e',
            style: TextStyle(color: colors.error),
          ),
        ),
        data: (project) {
          return RefreshIndicator(
            color: colors.accent,
            onRefresh: () async {
              ref.invalidate(projectDetailProvider(projectId));
              ref.invalidate(projectChecklistProvider(projectId));
              ref.invalidate(projectDirectEvidencesProvider(projectId));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OxBadge(
                    label: _projectStatusLabel(project.status),
                    status: _projectStatusBadge(project.status),
                  ),
                  const SizedBox(height: 24),
                  ProjectGalleryWidget(
                      projectId: projectId, showSectionTitle: true),
                  const SizedBox(height: 24),
                  Text(
                    'CHECKLIST DO PROJETO',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 12),
                  checklistAsync.when(
                    loading: () => CircularProgressIndicator(
                      color: colors.accent,
                    ),
                    error: (e, _) => Text(
                      'Erro ao carregar checklist: $e',
                      style: TextStyle(color: colors.error),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colors.divider),
                          ),
                          child: Text(
                            'Checklist ainda nao foi definido para este projeto.',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontFamily: 'Inter',
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: items
                            .map(
                              (item) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: colors.divider),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.done
                                          ? LucideIcons.checkCircle2
                                          : LucideIcons.circle,
                                      size: 18,
                                      color: item.done
                                          ? colors.accent
                                          : colors.textDisabled,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: TextStyle(
                                          color: colors.textPrimary,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _projectStatusLabel(String status) {
    switch (status) {
      case 'in_execution':
        return 'Em execucao';
      case 'completed':
      case 'closed':
        return 'Concluido';
      case 'closing':
        return 'Finalizacao';
      default:
        return 'Pendente';
    }
  }

  OxBadgeStatus _projectStatusBadge(String status) {
    switch (status) {
      case 'in_execution':
        return OxBadgeStatus.inProgress;
      case 'completed':
      case 'closed':
        return OxBadgeStatus.active;
      default:
        return OxBadgeStatus.neutral;
    }
  }
}
