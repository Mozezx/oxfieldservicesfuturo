import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/errors/user_error_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../models/geofence_state.dart';
import '../notifiers/time_session_notifier.dart';
import 'geofence_status_chip.dart';
import 'offline_sync_indicator.dart';
import 'pause_resume_button.dart';
import 'permission_warning_banner.dart';
import 'phase_timer_compact.dart';
import 'timer_format.dart';

/// Hero card that drives the phase cronómetro on [PhaseExecutionScreen].
/// Owns the 1Hz live tick (only while running) and routes all mutations
/// through [TimeSessionNotifier]. Five UI states map 1:1 to the spec:
/// idle, starting, running, paused (manual or geofence), and closing.
class PhaseTimerCard extends ConsumerStatefulWidget {
  const PhaseTimerCard({
    super.key,
    required this.phaseId,
    required this.phaseName,
    required this.phaseStatus,
    required this.canStart,
  });

  final String phaseId;
  final String phaseName;
  final String phaseStatus;

  /// `false` when the phase is in a status that doesn't accept a timer
  /// (e.g. completed/rejected). The card still renders to show accumulated
  /// time but the action button is disabled.
  final bool canStart;

  @override
  ConsumerState<PhaseTimerCard> createState() => _PhaseTimerCardState();
}

class _PhaseTimerCardState extends ConsumerState<PhaseTimerCard> {
  Timer? _tickTimer;
  PermissionStatus? _locationStatus;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshPermission() async {
    final status = await Permission.locationWhenInUse.status;
    if (!mounted) return;
    setState(() => _locationStatus = status);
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
    final ox = context.ox;
    final state = ref.watch(timeSessionNotifierProvider);
    final notifier = ref.read(timeSessionNotifierProvider.notifier);

    // Match the live tick to the running state.
    _ensureTickFor(state.isRunning);

    // Surface notifier errors as snackbars exactly once per emission.
    ref.listen(timeSessionNotifierProvider, (prev, next) {
      final err = next.lastError;
      if (err == null) return;
      if (prev?.lastError == err) return;
      final message = _errorMessageFor(t, err);
      final scaffold = ScaffoldMessenger.maybeOf(context);
      if (scaffold == null) return;

      if (err is AnotherPhaseActiveException) {
        final activePhaseId = err.activePhaseId;
        scaffold.showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: t.timerGoToActivePhase,
              textColor: Colors.white,
              onPressed: () {
                scaffold.hideCurrentSnackBar();
                context.push('/execution/$activePhaseId');
              },
            ),
          ),
        );
      } else {
        scaffold.showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    // O notifier é global (worker tem no máx 1 sessão ativa) — verificamos se a
    // sessão pertence a esta fase. Caso contrário, o card renderiza como idle:
    // a outra fase aparece com o seu próprio cronómetro no respectivo ecrã.
    final sessionBelongsToThisPhase =
        state.session?.phaseId == widget.phaseId;
    final visualState = _resolveVisualState(state, sessionBelongsToThisPhase);
    final accent = _accentFor(visualState);
    final hasActiveSession =
        state.hasActiveSession && sessionBelongsToThisPhase;
    final accumulated =
        sessionBelongsToThisPhase ? _accumulatedFor(state) : Duration.zero;

    final permissionDenied =
        _locationStatus != null && !_locationStatus!.isGranted;
    final phaseLocked = !widget.canStart;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ox.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.32), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          _AccentGlow(color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(
                  zone: state.zone,
                  running: state.isRunning,
                  phaseName: widget.phaseName,
                  showGeofence: hasActiveSession,
                ),
                const SizedBox(height: 14),
                _TimerDisplay(
                  duration: accumulated,
                  accent: accent,
                  statusLabel: _statusLabelFor(t, visualState),
                  running: state.isRunning,
                ),
                if (hasActiveSession && state.session != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(LucideIcons.clock3,
                          size: 13, color: ox.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        t.timerOpenedAt(formatHm(state.session!.openedAt)),
                        style: TextStyle(
                          color: ox.textMuted,
                          fontFamily: 'Inter',
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      const OfflineSyncIndicator(),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Spacer(),
                      OfflineSyncIndicator(),
                    ],
                  ),
                ],
                if (permissionDenied && !hasActiveSession) ...[
                  const SizedBox(height: 14),
                  PermissionWarningBanner(
                    message: t.timerPermissionRequired,
                    ctaLabel: t.timerPermissionGrant,
                    onPressed: () async {
                      await Permission.locationWhenInUse.request();
                      await Permission.locationAlways.request();
                      await _refreshPermission();
                    },
                  ),
                ],
                if (_isMissingCoordsError(state.lastError) &&
                    !hasActiveSession) ...[
                  const SizedBox(height: 14),
                  PermissionWarningBanner(
                    message: t.timerNoGeofenceConfigured,
                    ctaLabel: t.timerAskAdmin,
                    onPressed: () {},
                    tone: PermissionWarningTone.error,
                  ),
                ],
                const SizedBox(height: 14),
                _ActionRow(
                  visualState: visualState,
                  phaseLocked: phaseLocked,
                  permissionDenied: permissionDenied,
                  isStarting: state.isStarting,
                  isClosing: state.isClosing,
                  onStart: () => notifier.startPhase(widget.phaseId),
                  onPause: () => notifier.manualPause(),
                  onResume: () => notifier.manualResume(),
                  onComplete: () => _confirmComplete(context, notifier),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Duration _accumulatedFor(TimeSessionState state) {
    final base = Duration(milliseconds: state.accumulatedMs);
    final active = state.activeSegment;
    if (active == null) return base;
    final live = DateTime.now().toUtc().difference(active.startedAt);
    if (live.isNegative) return base;
    return base + live;
  }

  _VisualState _resolveVisualState(
    TimeSessionState state,
    bool sessionBelongsToThisPhase,
  ) {
    if (state.isClosing && sessionBelongsToThisPhase) return _VisualState.closing;
    if (state.isStarting) return _VisualState.starting;
    if (!state.hasActiveSession || !sessionBelongsToThisPhase) {
      return _VisualState.idle;
    }
    if (state.isRunning) return _VisualState.running;
    if (state.manualPause) return _VisualState.pausedManual;
    return _VisualState.pausedGeofence;
  }

  Color _accentFor(_VisualState s) {
    switch (s) {
      case _VisualState.running:
        return AppColors.primary;
      case _VisualState.pausedGeofence:
        return AppColors.warning;
      case _VisualState.pausedManual:
        return AppColors.info;
      case _VisualState.starting:
      case _VisualState.closing:
        return AppColors.primary;
      case _VisualState.idle:
        return AppColors.primary;
    }
  }

  String _statusLabelFor(AppLocalizations t, _VisualState s) {
    switch (s) {
      case _VisualState.idle:
        return t.timerStatusIdle;
      case _VisualState.starting:
        return t.timerStatusStarting;
      case _VisualState.running:
        return t.timerStatusRunning;
      case _VisualState.pausedManual:
        return t.timerStatusPausedManual;
      case _VisualState.pausedGeofence:
        return t.timerStatusPausedGeofence;
      case _VisualState.closing:
        return t.timerStatusClosing;
    }
  }

  String _errorMessageFor(AppLocalizations t, Object err) {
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

    // Extract specific error messages from backend 400 responses.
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
    }

    return UserErrorMessage.from(err, Localizations.localeOf(context));
  }

  Future<void> _confirmComplete(
    BuildContext context,
    TimeSessionNotifier notifier,
  ) async {
    await confirmAndStopPhase(context, notifier);
  }
}

enum _VisualState {
  idle,
  starting,
  running,
  pausedManual,
  pausedGeofence,
  closing,
}

/// Soft radial glow tinted to the accent — adds depth without flooding the
/// card. Positioned top-right so the eye lands on the time digits, not the
/// background.
class _AccentGlow extends StatelessWidget {
  const _AccentGlow({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -40,
      right: -40,
      child: IgnorePointer(
        child: Container(
          width: 160,
          height: 160,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.22),
                color.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.zone,
    required this.running,
    required this.phaseName,
    required this.showGeofence,
  });

  final GeofenceZone zone;
  final bool running;
  final String phaseName;
  final bool showGeofence;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.timerSectionLabel,
                style: TextStyle(
                  color: ox.textMuted,
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                phaseName,
                style: TextStyle(
                  color: ox.textStrong,
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (showGeofence) ...[
          const SizedBox(width: 10),
          GeofenceStatusChip(zone: zone, running: running),
        ],
      ],
    );
  }
}

class _TimerDisplay extends StatelessWidget {
  const _TimerDisplay({
    required this.duration,
    required this.accent,
    required this.statusLabel,
    required this.running,
  });

  final Duration duration;
  final Color accent;
  final String statusLabel;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Big tabular HH:MM:SS — single source of "this is a real timer"
        // emphasis. tabularFigures keeps the digits a fixed width so the
        // value doesn't wobble between ticks.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: ShaderMask(
            shaderCallback: (rect) => LinearGradient(
              colors: [
                ox.textStrong,
                accent,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(rect),
            blendMode: BlendMode.srcIn,
            child: Text(
              formatHms(duration),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 54,
                fontWeight: FontWeight.w800,
                height: 1.0,
                letterSpacing: -1.5,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: running ? 1.0 : 0.45),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              statusLabel,
              style: TextStyle(
                color: ox.textMuted,
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.visualState,
    required this.phaseLocked,
    required this.permissionDenied,
    required this.isStarting,
    required this.isClosing,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onComplete,
  });

  final _VisualState visualState;
  final bool phaseLocked;
  final bool permissionDenied;
  final bool isStarting;
  final bool isClosing;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    if (visualState == _VisualState.idle ||
        visualState == _VisualState.starting) {
      final blocked = phaseLocked || permissionDenied;
      return PauseResumeButton(
        action: TimerAction.start,
        label: t.timerStart,
        busy: isStarting,
        onPressed: blocked ? null : onStart,
      );
    }

    if (visualState == _VisualState.running) {
      return Row(
        children: [
          Expanded(
            child: PauseResumeButton(
              action: TimerAction.pause,
              label: t.timerPause,
              onPressed: onPause,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PauseResumeButton(
              action: TimerAction.complete,
              label: t.timerComplete,
              busy: isClosing,
              onPressed: onComplete,
            ),
          ),
        ],
      );
    }

    // Paused (manual or geofence) — show resume + complete side by side.
    return Row(
      children: [
        Expanded(
          child: PauseResumeButton(
            action: TimerAction.resume,
            label: t.timerResume,
            // Geofence-paused can only auto-resume when worker re-enters;
            // we still let manualResume() clear the manual flag so the next
            // ENTER transition starts a segment.
            onPressed:
                visualState == _VisualState.closing ? null : onResume,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PauseResumeButton(
            action: TimerAction.complete,
            label: t.timerComplete,
            busy: isClosing,
            onPressed: onComplete,
          ),
        ),
      ],
    );
  }
}

// Heuristic match for the backend's `BadRequestException('Project missing
// coordinates')`. If you introduce a typed error class on the api client,
// switch this to an `is` check.
bool _isMissingCoordsError(Object? err) {
  if (err == null) return false;
  final s = err.toString().toLowerCase();
  return s.contains('missing coordinates') ||
      s.contains('sem coordenadas') ||
      s.contains('missing geofence');
}
