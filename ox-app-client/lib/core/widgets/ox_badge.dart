import 'package:flutter/material.dart';
import '../theme/app_theme_colors.dart';

enum OxBadgeStatus {
  active,
  pending,
  rejected,
  neutral,
  inProgress,
}

class OxBadge extends StatelessWidget {
  const OxBadge({super.key, required this.label, required this.status});

  final String label;
  final OxBadgeStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = _bgColor(colors);
    final fg = _textColor(colors);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Color _bgColor(AppThemeColors colors) {
    switch (status) {
      case OxBadgeStatus.active:
        return colors.emeraldDim;
      case OxBadgeStatus.pending:
        return colors.warningAmber.withValues(alpha: 0.15);
      case OxBadgeStatus.rejected:
        return colors.errorRed.withValues(alpha: 0.15);
      case OxBadgeStatus.neutral:
        return colors.bgSubtle;
      case OxBadgeStatus.inProgress:
        return colors.primaryDim;
    }
  }

  Color _textColor(AppThemeColors colors) {
    switch (status) {
      case OxBadgeStatus.active:
        return colors.emeraldAccent;
      case OxBadgeStatus.pending:
        return colors.warningAmber;
      case OxBadgeStatus.rejected:
        return colors.errorRed;
      case OxBadgeStatus.neutral:
        return colors.textSecondary;
      case OxBadgeStatus.inProgress:
        return colors.primaryBlue;
    }
  }
}

OxBadgeStatus projectStatusToBadge(String status) {
  switch (status) {
    case 'in_execution':
    case 'closed':
    case 'validated':
      return OxBadgeStatus.active;
    case 'pending':
    case 'matched':
    case 'under_review':
      return OxBadgeStatus.pending;
    case 'rejected':
      return OxBadgeStatus.rejected;
    case 'in_progress':
    case 'active_escrow':
    case 'contract_signed':
      return OxBadgeStatus.inProgress;
    default:
      return OxBadgeStatus.neutral;
  }
}
