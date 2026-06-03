import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/errors/user_error_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../notifiers/time_session_notifier.dart';
import 'pause_resume_button.dart';
import 'timer_format.dart';

/// Visual context for [PhaseTimerCompact] — palette differs on the teal home
/// project card vs dark surfaces elsewhere.
enum TimerCompactVariant {
  onSurface,
  onGradient,
}

enum TimerCompactUiState {
  idle,
  starting,
  running,
  pausedManual,
  pausedGeofence,
  closing,
}

TimerCompactUiState resolveTimerCompactUi(
  TimeSessionState state,
  String phaseId,
) {
  final belongs = state.session?.phaseId == phaseId;
  if (state.isClosing && belongs) return TimerCompactUiState.closing;
  if (state.isStarting) return TimerCompactUiState.starting;
  if (!state.hasActiveSession || !belongs) return TimerCompactUiState.idle;
  if (state.isRunning) return TimerCompactUiState.running;
  if (state.manualPause) return TimerCompactUiState.pausedManual;
  return TimerCompactUiState.pausedGeofence;
}

/// Read-only timer digits for list cards (home project card).
class PhaseTimerCompact extends ConsumerStatefulWidget {
  const PhaseTimerCompact({
    super.key,
    required this.phaseId,
    this.variant = TimerCompactVariant.onGradient,
    this.startOnTapWhenIdle = false,
    this.tapToToggle = false,
    this.canStart = true,
  });

  final String phaseId;
  final TimerCompactVariant variant;

  /// Cartão da home: toque no relógio inicia quando ainda está idle.
  final bool startOnTapWhenIdle;

  /// Toque no relógio (os números) alterna iniciar → pausar → retomar a sessão.
  /// Substitui o botão dedicado de iniciar/pausar no cartão da home.
  final bool tapToToggle;

  final bool canStart;

  @override
  ConsumerState<PhaseTimerCompact> createState() => _PhaseTimerCompactState();
}

class _PhaseTimerCompactState extends ConsumerState<PhaseTimerCompact> {
  Timer? _tickTimer;

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  void _ensureTickFor(bool running) {
    if (running && _tickTimer == null) {
      _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!running && _tickTimer != null) {
      _tickTimer?.cancel();
      _tickTimer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final state = ref.watch(timeSessionNotifierProvider);
    final onGradient = widget.variant == TimerCompactVariant.onGradient;

    final sessionBelongsToThisPhase =
        state.session?.phaseId == widget.phaseId;
    final visualState = resolveTimerCompactUi(state, widget.phaseId);
    final running = visualState == TimerCompactUiState.running;
    _ensureTickFor(running);

    final accumulated = sessionBelongsToThisPhase
        ? _accumulatedFor(state)
        : Duration.zero;
    final notifier = ref.read(timeSessionNotifierProvider.notifier);
    final idle = visualState == TimerCompactUiState.idle ||
        visualState == TimerCompactUiState.starting;
    final canTapStart = widget.startOnTapWhenIdle &&
        widget.canStart &&
        idle &&
        !state.isStarting;

    final primary = onGradient ? Colors.white : AppColors.primary;
    final muted = onGradient
        ? Colors.white.withValues(alpha: 0.72)
        : AppColors.textSecondary;
    final accent = _accentFor(visualState, onGradient);

    final display = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatHms(accumulated),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.0,
            letterSpacing: -0.5,
            color: primary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _leadingStatusIndicator(visualState, accent, running),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                widget.tapToToggle
                    ? _toggleHintFor(t, visualState)
                    : _statusLabelFor(t, visualState),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: muted,
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        if (sessionBelongsToThisPhase && state.session != null) ...[
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.clock3, size: 10, color: muted),
              const SizedBox(width: 4),
              Text(
                t.timerOpenedAt(formatHm(state.session!.openedAt)),
                style: TextStyle(
                  color: muted,
                  fontFamily: 'Inter',
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ],
    );

    if (widget.tapToToggle) {
      final busy = visualState == TimerCompactUiState.starting ||
          visualState == TimerCompactUiState.closing;
      // Toque nos números alterna play/pause/retomar. Quando idle exige canStart.
      final enabled = !idle || widget.canStart;
      return GestureDetector(
        onTap: (busy || !enabled) ? null : _handleToggleTap,
        behavior: HitTestBehavior.opaque,
        child: display,
      );
    }

    if (!canTapStart) return display;

    return GestureDetector(
      onTap: () => notifier.startPhase(widget.phaseId),
      behavior: HitTestBehavior.opaque,
      child: display,
    );
  }

  void _handleToggleTap() {
    final state = ref.read(timeSessionNotifierProvider);
    final notifier = ref.read(timeSessionNotifierProvider.notifier);
    final ui = resolveTimerCompactUi(state, widget.phaseId);
    switch (ui) {
      case TimerCompactUiState.idle:
        if (widget.canStart) notifier.startPhase(widget.phaseId);
        break;
      case TimerCompactUiState.running:
        notifier.manualPause();
        break;
      case TimerCompactUiState.pausedManual:
      case TimerCompactUiState.pausedGeofence:
        notifier.manualResume();
        break;
      case TimerCompactUiState.starting:
      case TimerCompactUiState.closing:
        break;
    }
  }

  /// Dot estático (modo leitura) ou ícone play/pause/spinner (modo toggle), que
  /// sinaliza que tocar nos números controla o cronômetro.
  Widget _leadingStatusIndicator(
    TimerCompactUiState s,
    Color accent,
    bool running,
  ) {
    if (!widget.tapToToggle) {
      return Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: accent.withValues(alpha: running ? 1.0 : 0.5),
        ),
      );
    }
    if (s == TimerCompactUiState.starting || s == TimerCompactUiState.closing) {
      return SizedBox(
        width: 12,
        height: 12,
        child: CircularProgressIndicator(strokeWidth: 1.6, color: accent),
      );
    }
    return Icon(
      s == TimerCompactUiState.running ? LucideIcons.pause : LucideIcons.play,
      size: 12,
      color: accent,
    );
  }

  /// Rótulo de ação ao lado do ícone (reaproveita as chaves dos botões).
  String _toggleHintFor(AppLocalizations t, TimerCompactUiState s) {
    switch (s) {
      case TimerCompactUiState.idle:
        return t.timerStart;
      case TimerCompactUiState.starting:
        return t.timerStatusStarting;
      case TimerCompactUiState.running:
        return t.timerPause;
      case TimerCompactUiState.pausedManual:
      case TimerCompactUiState.pausedGeofence:
        return t.timerResume;
      case TimerCompactUiState.closing:
        return t.timerStatusClosing;
    }
  }

  Duration _accumulatedFor(TimeSessionState state) {
    final base = Duration(milliseconds: state.accumulatedMs);
    final active = state.activeSegment;
    if (active == null) return base;
    final live = DateTime.now().toUtc().difference(active.startedAt);
    if (live.isNegative) return base;
    return base + live;
  }

  Color _accentFor(TimerCompactUiState s, bool onGradient) {
    if (onGradient) {
      switch (s) {
        case TimerCompactUiState.running:
          return Colors.white;
        case TimerCompactUiState.pausedGeofence:
          return const Color(0xFFFFE082);
        case TimerCompactUiState.pausedManual:
          return const Color(0xFF90CAF9);
        default:
          return Colors.white70;
      }
    }
    switch (s) {
      case TimerCompactUiState.running:
        return AppColors.primary;
      case TimerCompactUiState.pausedGeofence:
        return AppColors.warning;
      case TimerCompactUiState.pausedManual:
        return AppColors.info;
      default:
        return AppColors.textSecondary;
    }
  }

  String _statusLabelFor(AppLocalizations t, TimerCompactUiState s) {
    switch (s) {
      case TimerCompactUiState.idle:
        return t.timerStatusIdle;
      case TimerCompactUiState.starting:
        return t.timerStatusStarting;
      case TimerCompactUiState.running:
        return t.timerStatusRunning;
      case TimerCompactUiState.pausedManual:
        return t.timerStatusPausedManual;
      case TimerCompactUiState.pausedGeofence:
        return t.timerStatusPausedGeofence;
      case TimerCompactUiState.closing:
        return t.timerStatusClosing;
    }
  }
}

/// Pausar / retomar / concluir fase no cartão da home (substitui "Continuar").
class PhaseTimerCompactActions extends ConsumerStatefulWidget {
  const PhaseTimerCompactActions({
    super.key,
    required this.phaseId,
    required this.canStart,
    this.variant = TimerCompactVariant.onGradient,
    this.homeProjectCard = false,
  });

  final String phaseId;
  final bool canStart;
  final TimerCompactVariant variant;

  /// Cartão teal da home: sempre [Pausar] + [Concluir fase] (nunca só Iniciar).
  final bool homeProjectCard;

  @override
  ConsumerState<PhaseTimerCompactActions> createState() =>
      _PhaseTimerCompactActionsState();
}

class _PhaseTimerCompactActionsState
    extends ConsumerState<PhaseTimerCompactActions> {
  PermissionStatus? _locationStatus;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
  }

  Future<void> _refreshPermission() async {
    final status = await Permission.locationWhenInUse.status;
    if (!mounted) return;
    setState(() => _locationStatus = status);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final state = ref.watch(timeSessionNotifierProvider);
    final notifier = ref.read(timeSessionNotifierProvider.notifier);
    final buttonVariant = widget.variant == TimerCompactVariant.onGradient
        ? TimerButtonVariant.gradient
        : TimerButtonVariant.surface;

    ref.listen(timeSessionNotifierProvider, (prev, next) {
      final err = next.lastError;
      if (err == null) return;
      if (prev?.lastError == err) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(_timerErrorMessage(t, err, Localizations.localeOf(context))),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    });

    final ui = resolveTimerCompactUi(state, widget.phaseId);
    final permissionDenied =
        _locationStatus != null && !_locationStatus!.isGranted;
    final phaseLocked = !widget.canStart;
    final blocked = phaseLocked || permissionDenied;

    // Cartão da home: um único botão "Concluir fase". Iniciar/pausar/retomar
    // passou para o toque nos números do cronômetro (PhaseTimerCompact.tapToToggle).
    if (widget.homeProjectCard) {
      final canComplete = ui == TimerCompactUiState.running ||
          ui == TimerCompactUiState.pausedManual ||
          ui == TimerCompactUiState.pausedGeofence;
      return PauseResumeButton(
        action: TimerAction.complete,
        label: t.timerComplete,
        busy: state.isClosing,
        variant: buttonVariant,
        height: 44,
        onPressed:
            canComplete ? () => confirmAndStopPhase(context, notifier) : null,
      );
    }

    if (ui == TimerCompactUiState.idle || ui == TimerCompactUiState.starting) {
      return PauseResumeButton(
        action: TimerAction.start,
        label: t.timerStart,
        busy: state.isStarting,
        variant: buttonVariant,
        height: 44,
        onPressed: blocked ? null : () => notifier.startPhase(widget.phaseId),
      );
    }

    if (ui == TimerCompactUiState.running) {
      return Row(
        children: [
          Expanded(
            child: PauseResumeButton(
              action: TimerAction.pause,
              label: t.timerPause,
              variant: buttonVariant,
              height: 44,
              onPressed: () => notifier.manualPause(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PauseResumeButton(
              action: TimerAction.complete,
              label: t.timerComplete,
              busy: state.isClosing,
              variant: buttonVariant,
              height: 44,
              onPressed: () => confirmAndStopPhase(context, notifier),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: PauseResumeButton(
            action: TimerAction.resume,
            label: t.timerResume,
            variant: buttonVariant,
            height: 44,
            onPressed:
                ui == TimerCompactUiState.closing ? null : () => notifier.manualResume(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PauseResumeButton(
            action: TimerAction.complete,
            label: t.timerComplete,
            busy: state.isClosing,
            variant: buttonVariant,
            height: 44,
            onPressed: () => confirmAndStopPhase(context, notifier),
          ),
        ),
      ],
    );
  }
}

Future<void> confirmAndStopPhase(
  BuildContext context,
  TimeSessionNotifier notifier,
) async {
  final t = AppLocalizations.of(context)!;
  final ox = context.ox;
  final confirm = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: ox.surface,
      title: Text(
        t.timerStopConfirmTitle,
        style: TextStyle(
          color: ox.textStrong,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        t.timerStopConfirmBody,
        style: TextStyle(
          color: ox.textMuted,
          fontFamily: 'Inter',
          fontSize: 14,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(t.commonCancel, style: TextStyle(color: ox.textMuted)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.success),
          child: Text(t.timerStopConfirmAction),
        ),
      ],
    ),
  );
  if (confirm == true) {
    await notifier.stopPhase();
  }
}

String _timerErrorMessage(AppLocalizations t, Object err, [dynamic locale]) {
  final s = err.toString();
  if (s.contains('Outra fase') || s.contains('Another phase')) {
    return t.timerErrorAnotherActive;
  }
  if (s.contains('Localização') || s.contains('Location')) {
    return t.timerErrorLocationUnavailable;
  }
  if (s.contains('autenticado') || s.contains('authenticated')) {
    return t.timerErrorNotAuthenticated;
  }

  if (err is DioException) {
    final data = err.response?.data;
    final backendMsg = data is Map ? (data['message'] as String? ?? '') : '';

    if (backendMsg.contains('Fora do raio')) {
      final distMatch = RegExp(r'(\d+) m do local').firstMatch(backendMsg);
      final maxMatch = RegExp(r'máx (\d+) m').firstMatch(backendMsg);
      if (distMatch != null && maxMatch != null) {
        return t.timerErrorOutsideGeofenceDist(
            distMatch.group(1)!, maxMatch.group(1)!);
      }
      return t.timerErrorOutsideGeofence;
    }

    if (backendMsg.contains('não atribuído') ||
        backendMsg.contains('não está mais atribuído')) {
      return t.timerErrorNotAssigned;
    }

    if (backendMsg.contains('Não é possível iniciar') ||
        backendMsg.contains('fase com status')) {
      return t.timerErrorPhaseInvalidStatus;
    }

    if (locale != null) return UserErrorMessage.from(err, locale);
  }

  return t.errorApiFailed;
}
