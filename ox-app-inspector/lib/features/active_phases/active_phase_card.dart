import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../l10n/app_localizations.dart';
import 'active_phase.dart';

class ActivePhaseCard extends StatefulWidget {
  const ActivePhaseCard({super.key, required this.phase, this.compact = false});

  final ActivePhase phase;
  final bool compact;

  @override
  State<ActivePhaseCard> createState() => _ActivePhaseCardState();
}

class _ActivePhaseCardState extends State<ActivePhaseCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String _elapsed(DateTime startedAt) {
    final diff = DateTime.now().difference(startedAt);
    if (diff.inHours >= 1) return '${diff.inHours}h ${diff.inMinutes % 60}min';
    if (diff.inMinutes >= 1) return '${diff.inMinutes} min';
    return '< 1 min';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final phase = widget.phase;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.ox.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.ox.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status indicator — pulsing for in_progress, static for pending
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: phase.status == 'in_progress'
                ? AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary
                            .withValues(alpha: 0.4 + _pulse.value * 0.6),
                      ),
                    ),
                  )
                : Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.textDisabled,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phase.phaseName,
                  style: TextStyle(
                    color: context.ox.textStrong,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  phase.projectName,
                  style: TextStyle(
                    color: context.ox.textMuted,
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: phase.status == 'in_progress'
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : AppColors.surface2,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    phase.status == 'in_progress'
                        ? AppLocalizations.of(context).phaseStatusInProgress
                        : AppLocalizations.of(context).phaseStatusPending,
                    style: TextStyle(
                      color: phase.status == 'in_progress'
                          ? AppColors.primary
                          : context.ox.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
                if (!widget.compact) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(LucideIcons.user, size: 12,
                          color: context.ox.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          phase.workerName,
                          style: TextStyle(
                            color: context.ox.textMuted,
                            fontSize: 11,
                            fontFamily: 'Inter',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(LucideIcons.clock, size: 12,
                          color: context.ox.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        '${t.startedAt}: ${_elapsed(phase.startedAt)}',
                        style: TextStyle(
                          color: context.ox.textMuted,
                          fontSize: 11,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                  if (phase.address != null || phase.hasLocation) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(LucideIcons.mapPin, size: 12,
                            color: AppColors.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            phase.address ?? t.noLocationAvailable,
                            style: TextStyle(
                              color: context.ox.textMuted,
                              fontSize: 11,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
          // Worker avatar
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primaryLight,
            backgroundImage: phase.workerAvatar != null
                ? NetworkImage(phase.workerAvatar!)
                : null,
            child: phase.workerAvatar == null
                ? Text(
                    phase.workerName.isNotEmpty
                        ? phase.workerName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
