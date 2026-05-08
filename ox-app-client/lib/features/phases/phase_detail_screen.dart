import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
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
      appBar: const OxAppBar(title: 'Detalhes da Fase'),
      body: phaseAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
          child:
              Text('Erro: $e', style: const TextStyle(color: AppColors.error)),
        ),
        data: (phase) {
          final l = AppLocalizations.of(context)!;
          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async =>
                ref.invalidate(phaseDetailProvider(phaseId!)),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fase ${phase.order} — ${phase.name}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    OxBadge(
                      label: _phaseStatusLabel(
                          _normalizePhaseStatus(phase.status)),
                      status: _phaseBadge(_normalizePhaseStatus(phase.status)),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '€ ${phase.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  if (phase.assignedWorkerName != null) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundImage: phase.assignedWorkerAvatarUrl != null
                            ? NetworkImage(phase.assignedWorkerAvatarUrl!)
                            : null,
                        child: phase.assignedWorkerAvatarUrl == null
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      title: Text(l.phaseDetailResponsibleTitle),
                      subtitle: Text(phase.assignedWorkerName!),
                    ),
                    const SizedBox(height: 24),
                  ],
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
                ],
              ),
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
    final projectAsync = ref.watch(projectDetailProvider(projectId));
    final checklistAsync = ref.watch(projectChecklistProvider(projectId));

    return Scaffold(
      appBar: const OxAppBar(title: 'Detalhes do Projeto'),
      body: projectAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
        error: (e, _) => Center(
          child: Text(
            'Erro: $e',
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (project) {
          return RefreshIndicator(
            color: AppColors.accent,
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
                    style: const TextStyle(
                      color: AppColors.textPrimary,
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
                  const Text(
                    'CHECKLIST DO PROJETO',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 12),
                  checklistAsync.when(
                    loading: () => const CircularProgressIndicator(
                      color: AppColors.accent,
                    ),
                    error: (e, _) => Text(
                      'Erro ao carregar checklist: $e',
                      style: const TextStyle(color: AppColors.error),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: const Text(
                            'Checklist ainda nao foi definido para este projeto.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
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
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.divider),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.done
                                          ? LucideIcons.checkCircle2
                                          : LucideIcons.circle,
                                      size: 18,
                                      color: item.done
                                          ? AppColors.accent
                                          : AppColors.textDisabled,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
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
