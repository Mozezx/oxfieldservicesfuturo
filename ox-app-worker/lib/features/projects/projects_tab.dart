import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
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
        result = result
            .where((j) => ['closed', 'closing'].contains(j.status))
            .toList();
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
    final jobsAsync = ref.watch(activeJobsProvider);
    final filters = [
      t.projectsFilterAll,
      t.projectsFilterActive,
      t.projectsFilterCompleted
    ];

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: Column(
        children: [
          // Top bar
          Container(
            color: AppColors.navBackground,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              bottom: 12,
            ),
            child: Column(
              children: [
                // Title row
                Row(
                  children: [
                    Text(
                      t.projectsTitle,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () async {
                        await evictWorkerJobsListCaches(ref);
                        ref.invalidate(activeJobsProvider);
                      },
                      icon: const Icon(LucideIcons.refreshCw, size: 20),
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Search
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: 'Inter',
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: t.projectsSearchHint,
                    prefixIcon: const Icon(LucideIcons.search,
                        size: 18, color: AppColors.textTertiary),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(LucideIcons.x,
                                size: 16, color: AppColors.textTertiary),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surface2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(filters.length, (i) {
                      final sel = _filterIndex == i;
                      return Padding(
                        padding: EdgeInsets.only(
                            right: i < filters.length - 1 ? 8 : 0),
                        child: GestureDetector(
                          onTap: () => setState(() => _filterIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 7),
                            decoration: BoxDecoration(
                              color:
                                  sel ? AppColors.primary : AppColors.surface2,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              filters[i],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textSecondary,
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
                if (filtered.isEmpty) {
                  return OxEmptyState(
                    icon: LucideIcons.briefcase,
                    title: t.projectsEmptyTitle,
                    subtitle: _query.isNotEmpty
                        ? t.projectsNoResults(_query)
                        : t.projectsEmptySubtitle,
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    await evictWorkerJobsListCaches(ref);
                    ref.invalidate(activeJobsProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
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

  String _roleLabel(AppLocalizations t) {
    switch (job.assignmentRole) {
      case 'lead_worker':
        return t.projectsRoleLead;
      case 'supervisor':
        return t.jobRoleSupervisor;
      case 'field_worker':
        return t.projectsRoleField;
      default:
        return '';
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Color indicator thumbnail
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(LucideIcons.briefcase, size: 24, color: _statusColor),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          job.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFamily: 'Inter',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (pinnedLabel?.backgroundColor ??
                                  _statusColor.withValues(alpha: 0.12))
                              .withValues(
                            alpha: pinnedLabel == null ? 0.12 : 1,
                          ),
                          borderRadius: BorderRadius.circular(6),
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
                  if (job.location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(LucideIcons.mapPin,
                            size: 11, color: AppColors.textTertiary),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            job.location,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (job.phases.isNotEmpty) ...[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: AppColors.surface2,
                              valueColor: AlwaysStoppedAnimation(_statusColor),
                              minHeight: 3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          t.projectsPhasesProgress(
                            job.completedPhases,
                            job.phases.length,
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                      if (_roleLabel(t).isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surface2,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _roleLabel(t),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(LucideIcons.chevronRight,
                size: 16, color: AppColors.textTertiary),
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
      baseColor: AppColors.surface2,
      highlightColor: AppColors.surface3,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
