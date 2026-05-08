import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../core/errors/user_error_message.dart';
import '../../l10n/app_localizations.dart';
import '../notifications/notifications_provider.dart';
import '../payments/payments_provider.dart';
import '../projects/projects_provider.dart';
import '../workers/workers_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final projects = ref.watch(adminProjectsProvider(const ProjectFilters()));
    final workers = ref.watch(adminWorkersProvider(const WorkerFilters()));
    final payments = ref.watch(adminPaymentsProvider(const PaymentFilters()));
    final unread = ref.watch(adminUnreadNotificationsProvider);
    final projectsNoWorkers = ref.watch(projectsWithoutWorkersCountProvider);

    final projectsCount = projects.valueOrNull?.length ?? 0;
    final workersAvailable =
        workers.valueOrNull?.where((w) => w.available).length ?? 0;
    final pendingPayments =
        payments.valueOrNull?.where((p) => p.status == 'held').length ?? 0;
    final unreadCount = unread.valueOrNull ?? 0;
    final recentProjects =
        projects.valueOrNull?.take(5).toList() ?? const <AdminProject>[];

    return Scaffold(
      appBar: OxAppBar(title: t.navDashboard),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t.dashboardSummary,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
            children: [
              _KpiCard(
                  label: t.navProjects,
                  value: '$projectsCount',
                  icon: Icons.work_outline),
              _KpiCard(
                  label: t.dashboardWorkersActive,
                  value: '$workersAvailable',
                  icon: Icons.engineering_outlined),
              _KpiCard(
                  label: t.dashboardPendingPayments,
                  value: '$pendingPayments',
                  icon: Icons.payments_outlined),
              _KpiCard(
                  label: t.dashboardUnread,
                  value: '$unreadCount',
                  icon: Icons.notifications_none_outlined),
            ],
          ),
          const SizedBox(height: 18),
          projectsNoWorkers.when(
            data: (count) {
              if (count <= 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: OxCard(
                  onTap: () => context.push('/projects?noWorkers=true'),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppColors.warning, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.dashboardProjectsNoWorkers(count),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right,
                          color: AppColors.textSecondary),
                    ],
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          Text(
            t.dashboardQuickAccess,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OxCard(
                  onTap: () => context.push('/projects/new'),
                  child: _QuickAction(
                      icon: Icons.add_task_outlined,
                      label: t.dashboardNewProject),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OxCard(
                  onTap: () => context.push('/notifications/send'),
                  child: _QuickAction(
                      icon: Icons.send_outlined,
                      label: t.dashboardSendNotification),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            t.dashboardRecentProjects,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (projects.isLoading)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator()))
          else if (projects.hasError)
            Text(
              UserErrorMessage.from(
                  projects.error!, Localizations.localeOf(context)),
              style: const TextStyle(color: AppColors.error),
            )
          else if (recentProjects.isEmpty)
            Text(t.noRecentProjects,
                style: const TextStyle(color: AppColors.textSecondary))
          else
            ...recentProjects.map(
              (project) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OxCard(
                  onTap: () => context.push('/projects/${project.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${project.status} • \$${project.budget.toStringAsFixed(2)}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard(
      {required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return OxCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accent),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accent),
        const SizedBox(height: 8),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textPrimary)),
      ],
    );
  }
}
