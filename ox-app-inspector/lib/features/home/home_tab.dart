import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../active_phases/active_phase_card.dart';
import '../active_phases/active_phases_provider.dart';
import '../reviews/reviews_provider.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final reviewsAsync = ref.watch(pendingReviewsProvider);
    final phasesAsync = ref.watch(activePhasesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.qualityControl),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(pendingReviewsProvider);
          ref.invalidate(activePhasesProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Resumo ────────────────────────────────────────────────
              Text(
                t.summary.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 12),
              reviewsAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary)),
                error: (e, _) => Text(e.toString(),
                    style: const TextStyle(color: AppColors.error)),
                data: (phases) {
                  final pending = phases.length;
                  final withGps =
                      phases.where((p) => p.latitude != null).length;

                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: LucideIcons.clipboardList,
                              label: t.pending,
                              value: '$pending',
                              color: AppColors.warning,
                              onTap: () => context.go('/reviews'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              icon: LucideIcons.mapPin,
                              label: t.withGps,
                              value: '$withGps',
                              color: AppColors.info,
                              onTap: () => context.go('/active-phases'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (pending == 0)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.checkCircle2,
                                  color: AppColors.success, size: 28),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  t.allReviewedMessage,
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontSize: 14,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Text(
                          t.awaitingReview.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            fontFamily: 'Inter',
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...phases.take(3).map(
                              (phase) => _QuickReviewTile(
                                phase: phase,
                                onTap: () =>
                                    context.go('/reviews/${phase.id}'),
                              ),
                            ),
                        if (phases.length > 3) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => context.go('/reviews'),
                              child: Text(t.seeAll(phases.length)),
                            ),
                          ),
                        ],
                      ],
                    ],
                  );
                },
              ),

              const SizedBox(height: 32),

              // ── Projetos em execução ──────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.projectsInExecution.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.go('/active-phases'),
                    child: Text(
                      t.seeActivePhases,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              phasesAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary)),
                error: (_, __) => const SizedBox.shrink(),
                data: (phases) {
                  if (phases.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          const Icon(LucideIcons.activity,
                              size: 18, color: AppColors.textDisabled),
                          const SizedBox(width: 10),
                          Text(
                            t.emptyStateNoActivePhases,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: phases
                        .take(3)
                        .map((p) => ActivePhaseCard(phase: p, compact: true))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickReviewTile extends StatelessWidget {
  const _QuickReviewTile({required this.phase, required this.onTap});

  final PendingReviewPhase phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.warning,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    phase.project.title,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontFamily: 'Inter',
                    ),
                  ),
                  Text(
                    'Fase ${phase.order}: ${phase.name}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight,
                size: 16, color: AppColors.textDisabled),
          ],
        ),
      ),
    );
  }
}
