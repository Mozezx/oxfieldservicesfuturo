import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../models/geofence_state.dart';

/// Pill that surfaces the current geofence classification. The icon + tone
/// swap as the worker crosses the radius — green inside, amber outside, grey
/// while the SM hasn't seen a GPS fix yet. The dot pulses while running so
/// the chip reads as "live", not stale.
class GeofenceStatusChip extends StatelessWidget {
  const GeofenceStatusChip({
    super.key,
    required this.zone,
    required this.running,
  });

  final GeofenceZone zone;

  /// Drives the live-dot pulse — only animates while the cronómetro is
  /// actually counting.
  final bool running;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;

    final (label, color, icon) = switch (zone) {
      GeofenceZone.insideStable => (
          t.timerInsideSite,
          AppColors.success,
          LucideIcons.mapPin,
        ),
      GeofenceZone.outsideStable => (
          t.timerOutsideSite,
          AppColors.warning,
          LucideIcons.mapPinOff,
        ),
      GeofenceZone.unknown => (
          t.timerLocationUnknown,
          ox.textMuted,
          LucideIcons.compass,
        ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LiveDot(color: color, pulse: running && zone == GeofenceZone.insideStable),
          const SizedBox(width: 6),
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.color, required this.pulse});

  final Color color;
  final bool pulse;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.pulse) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _LiveDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.pulse && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final v = _ctrl.value;
        final ringSize = 8.0 + 8.0 * v;
        final ringAlpha = (1.0 - v) * 0.35;
        return SizedBox(
          width: 16,
          height: 16,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.pulse)
                Container(
                  width: ringSize,
                  height: ringSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: ringAlpha),
                  ),
                ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
