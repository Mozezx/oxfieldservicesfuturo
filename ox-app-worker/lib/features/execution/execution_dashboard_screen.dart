import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_badge.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_loading.dart';
import '../../l10n/app_localizations.dart';
import '../../core/errors/user_error_message.dart';
import '../jobs/jobs_provider.dart';
import 'execution_provider.dart';

class ExecutionDashboardScreen extends ConsumerWidget {
  const ExecutionDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final groupsAsync = ref.watch(activePhasesProvider);

    return Scaffold(
      appBar: OxAppBar(title: t.executionTitle),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async {
          await evictWorkerJobsListCaches(ref);
          ref.invalidate(activeJobsProvider);
          ref.invalidate(activePhasesProvider);
        },
        child: groupsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              children: [
                OxJobCardSkeleton(),
                SizedBox(height: 12),
                OxJobCardSkeleton(),
              ],
            ),
          ),
          error: (e, _) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              child: Center(
                child: Text(
                  UserErrorMessage.from(e, Localizations.localeOf(context)),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
          ),
          data: (groups) {
            if (groups.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 80),
                  OxEmptyState(
                    icon: LucideIcons.clipboardList,
                    title: t.executionNoPhases,
                    subtitle: t.executionNoPhasesSubtitle,
                  ),
                ],
              );
            }

            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              itemCount: groups.length,
              itemBuilder: (ctx, i) => _JobGroupCard(group: groups[i]),
            );
          },
        ),
      ),
    );
  }
}

class _JobGroupCard extends StatelessWidget {
  const _JobGroupCard({required this.group});
  final JobPhasesGroup group;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.job.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(LucideIcons.mapPin,
                              size: 13, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              group.job.location,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (group.job.assignmentRole != null) ...[
                        const SizedBox(height: 10),
                        Chip(
                          label: Text(
                            _assignmentRoleLabel(t, group.job.assignmentRole!),
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor:
                              AppColors.accent.withValues(alpha: 0.12),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.divider, height: 1),
          Builder(
            builder: (ctx) {
              final t = AppLocalizations.of(ctx)!;
              final myActive = group.myPhases
                  .where((p) =>
                      p.status == 'pending' || p.status == 'in_progress')
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.executionYourPhases(myActive.length),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.1,
                            fontFamily: 'Inter',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.executionFullProjectPhases(group.job.phases.length),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...myActive.map((p) => _PhaseTile(job: group.job, phase: p)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: TextButton(
                      onPressed: () => ctx.push('/jobs/${group.job.id}'),
                      child: Text(t.executionViewAllPhases),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PhaseTile extends StatelessWidget {
  const _PhaseTile({required this.job, required this.phase});
  final JobModel job;
  final JobPhaseModel phase;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return InkWell(
      onTap: () => context.push('/execution/${phase.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                '${phase.order}',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    phase.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      OxBadge(
                        label: _phaseStatusLabel(t, phase.status),
                        status: phaseStatusToBadge(phase.status),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '€ ${phase.amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight,
                size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

String _assignmentRoleLabel(AppLocalizations t, String role) {
  switch (role) {
    case 'lead_worker':
      return t.jobRoleLeadWorker;
    case 'field_worker':
      return t.jobRoleFieldWorker;
    case 'supervisor':
      return t.jobRoleSupervisor;
    default:
      return role;
  }
}

String _phaseStatusLabel(AppLocalizations t, String status) {
  switch (status) {
    case 'in_progress':
      return t.phaseStatusInProgress;
    case 'completed':
      return t.phaseStatusValidated;
    case 'pending':
    default:
      return t.phaseStatusAwaitingStart;
  }
}
