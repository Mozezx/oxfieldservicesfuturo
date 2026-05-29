import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Banner used by the timer card when the cronómetro cannot start — either
/// because location permission isn't granted or the project has no geofence
/// configured. Both conditions are blocking but produce a friendly CTA.
class PermissionWarningBanner extends StatelessWidget {
  const PermissionWarningBanner({
    super.key,
    required this.message,
    required this.ctaLabel,
    required this.onPressed,
    this.tone = PermissionWarningTone.warning,
  });

  final String message;
  final String ctaLabel;
  final VoidCallback onPressed;
  final PermissionWarningTone tone;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    final color = switch (tone) {
      PermissionWarningTone.warning => AppColors.warning,
      PermissionWarningTone.error => AppColors.error,
    };
    final icon = switch (tone) {
      PermissionWarningTone.warning => LucideIcons.alertTriangle,
      PermissionWarningTone.error => LucideIcons.alertOctagon,
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: ox.textStrong,
                fontFamily: 'Inter',
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              textStyle: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 0.2,
              ),
            ),
            child: Text(ctaLabel),
          ),
        ],
      ),
    );
  }
}

enum PermissionWarningTone { warning, error }
