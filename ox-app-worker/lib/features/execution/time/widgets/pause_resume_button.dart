import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Primary action of the timer card. Renders as one of four states:
/// start (idle), pause (running), resume (paused), or finish (concluir fase).
/// Each variant keeps the same footprint (52pt height, full-width) so the
/// card doesn't reflow when the state machine flips between them.
enum TimerAction { start, pause, resume, complete }

/// Surface (dark card) vs gradient home project card palettes.
enum TimerButtonVariant { surface, gradient }

class PauseResumeButton extends StatelessWidget {
  const PauseResumeButton({
    super.key,
    required this.action,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.variant = TimerButtonVariant.surface,
    this.height = 52,
  });

  final TimerAction action;
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final TimerButtonVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    final onGradient = variant == TimerButtonVariant.gradient;
    final (bg, fg, icon) = switch ((action, onGradient)) {
      (TimerAction.start, false) => (
          AppColors.primary,
          Colors.white,
          LucideIcons.play,
        ),
      (TimerAction.start, true) => (
          Colors.white,
          AppColors.primaryDark,
          LucideIcons.play,
        ),
      (TimerAction.pause, false) => (
          ox.surface3,
          ox.textStrong,
          LucideIcons.pause,
        ),
      (TimerAction.pause, true) => (
          Colors.white.withValues(alpha: 0.2),
          Colors.white,
          LucideIcons.pause,
        ),
      (TimerAction.resume, false) => (
          AppColors.primary,
          Colors.white,
          LucideIcons.play,
        ),
      (TimerAction.resume, true) => (
          Colors.white,
          AppColors.primaryDark,
          LucideIcons.play,
        ),
      (TimerAction.complete, _) => (
          AppColors.success,
          Colors.white,
          LucideIcons.checkCircle2,
        ),
    };

    final disabled = onPressed == null || busy;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton.icon(
        onPressed: disabled ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.45),
          disabledForegroundColor: fg.withValues(alpha: 0.65),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        icon: busy
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(fg),
                ),
              )
            : Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
