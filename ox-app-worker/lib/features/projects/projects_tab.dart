import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../l10n/app_localizations.dart';
import '../jobs/jobs_provider.dart';
import 'project_labels_store.dart';

class ProjectsTab extends ConsumerStatefulWidget {
  const ProjectsTab({super.key});

  @override
  ConsumerState<ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends ConsumerState<ProjectsTab> {
  final _searchController = TextEditingController();
  String _query = '';
  int _filterIndex = 0; // 0=Todos, 1=Ativos, 2=Concluídos

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<JobModel> _applyFilters(List<JobModel> jobs) {
    var result = jobs;

    switch (_filterIndex) {
      case 1:
        result = result
            .where((j) => ['in_execution', 'contract_signed', 'active_escrow']
                .contains(j.status))
            .toList();
        break;
      case 2:
        result = result.where((j) {
          if (['closed', 'closing'].contains(j.status)) return true;
          // Projeto ainda in_execution mas todas as fases aprovadas pelo inspector
          return j.phases.isNotEmpty &&
              j.phases.every((p) => p.status == 'completed');
        }).toList();
        break;
    }

    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      result = result
          .where((j) =>
              j.title.toLowerCase().contains(q) ||
              j.location.toLowerCase().contains(q))
          .toList();
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final jobsAsync = ref.watch(workerJobsProvider);
    final filters = [
      t.projectsFilterAll,
      t.projectsFilterActive,
      t.projectsFilterCompleted
    ];

    return Scaffold(
      body: Column(
        children: [
          // Top bar
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 12,
              left: 20,
              right: 20,
              bottom: 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row
                Row(
                  children: [
                    Text(
                      t.projectsTitle,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () async {
                        await evictWorkerJobsListCaches(ref);
                        ref.invalidate(workerJobsProvider);
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(LucideIcons.refreshCw,
                            size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Search
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(
                    fontSize: 14,
                    fontFamily: 'Inter',
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: t.projectsSearchHint,
                    prefixIcon: Icon(LucideIcons.search,
                        size: 18,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.4)),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(LucideIcons.x, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                // Filter pills in a full-width row
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(32),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: List.generate(filters.length, (i) {
                      final sel = _filterIndex == i;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _filterIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              filters[i],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: sel
                                    ? Colors.white
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.55),
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: jobsAsync.when(
              // Mantém a lista visível durante invalidate (ex: retorno do background offline).
              // Sem isso, projetos somem brevemente enquanto o provider recarrega.
              skipLoadingOnReload: true,
              loading: () => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                itemBuilder: (_, __) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _ProjectListCardSkeleton(),
                ),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: OxEmptyState(
                    icon: LucideIcons.briefcase,
                    title: _isNoProjectsError(e)
                        ? t.projectsUnavailableTitle
                        : t.projectsLoadFailedTitle,
                    subtitle: _isNoProjectsError(e)
                        ? t.projectsUnavailableSubtitle
                        : UserErrorMessage.from(
                            e, Localizations.localeOf(context)),
                  ),
                ),
              ),
              data: (jobs) {
                final filtered = _applyFilters(jobs);

                Future<void> doRefresh() async {
                  await evictWorkerJobsListCaches(ref);
                  ref.invalidate(workerJobsProvider);
                }

                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: doRefresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.55,
                          child: OxEmptyState(
                            icon: LucideIcons.briefcase,
                            title: t.projectsEmptyTitle,
                            subtitle: _query.isNotEmpty
                                ? t.projectsNoResults(_query)
                                : t.projectsEmptySubtitle,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: doRefresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ProjectListCard(job: filtered[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

bool _isNoProjectsError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    return status == 403 || status == 404;
  }
  return false;
}

// ─── Project List Card ────────────────────────────────────────────────────────

class _ProjectListCard extends ConsumerWidget {
  const _ProjectListCard({required this.job});
  final JobModel job;

  Color get _statusColor {
    switch (job.status) {
      case 'in_execution':
        return AppColors.primary;
      case 'contract_signed':
      case 'active_escrow':
        return AppColors.info;
      case 'closing':
        return AppColors.warning;
      case 'closed':
        return AppColors.success;
      default:
        return AppColors.textSecondary;
    }
  }

  String _statusLabel(AppLocalizations t) {
    switch (job.status) {
      case 'in_execution':
        return t.statusInExecution;
      case 'contract_signed':
        return t.projectsStatusSign;
      case 'active_escrow':
        return t.projectsStatusActive;
      case 'matched':
        return t.projectStatusAwaiting;
      case 'closing':
        return t.projectStatusClosing;
      case 'closed':
        return t.projectStatusClosed;
      default:
        return job.status;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final progress =
        job.phases.isEmpty ? 0.0 : job.completedPhases / job.phases.length;
    final selectedLabels = job.workerVisibleLabelIds;
    final pinnedLabel = selectedLabels.isNotEmpty
        ? projectLabelById(selectedLabels.first)
        : null;

    return GestureDetector(
      onTap: () => context.push('/jobs/${job.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            left: BorderSide(color: _statusColor, width: 4),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontFamily: 'Inter',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (job.location.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          job.location,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.5),
                            fontFamily: 'Inter',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Status chip
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    pinnedLabel?.label ?? _statusLabel(t),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pinnedLabel?.textColor ?? _statusColor,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ],
            ),
            if (job.phases.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: context.ox.surface3,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.primary),
                        minHeight: 5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    t.projectsPhasesProgress(
                        job.completedPhases, job.phases.length),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProjectListCardSkeleton extends StatelessWidget {
  const _ProjectListCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: context.ox.surface2,
      highlightColor: context.ox.surface3,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: context.ox.surface2,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
