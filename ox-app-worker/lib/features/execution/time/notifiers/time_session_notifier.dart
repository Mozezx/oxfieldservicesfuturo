import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/location/background_location_service.dart';
import '../../../../core/location/models/location_sample.dart';
import '../../../../core/sync/time_events_sync.dart';
import '../models/client_event.dart';
import '../models/geofence_state.dart';
import '../models/time_segment.dart';
import '../models/time_session.dart';
import '../repositories/time_api_client.dart';
import '../repositories/time_session_repository.dart';
import 'geofence_state_machine.dart';

/// High-level state surfaced to the UI (M8 will consume this).
@immutable
class TimeSessionState {
  const TimeSessionState({
    this.session,
    this.activeSegment,
    this.zone = GeofenceZone.unknown,
    this.manualPause = false,
    this.accumulatedMs = 0,
    this.isStarting = false,
    this.isClosing = false,
    this.lastError,
  });

  /// Local mirror of the server-side session. `null` while idle.
  final TimeSession? session;

  /// The currently open (un-ended) segment, if the cronómetro is running.
  /// When this is non-null the UI shows the live tick.
  final TimeSegment? activeSegment;

  /// Last classification from the state machine. Drives the geofence chip in
  /// the timer card (M8).
  final GeofenceZone zone;

  /// `true` when the worker pressed "Pausar" manually. Manual overrides
  /// geofence-driven resumes while this bit is set.
  final bool manualPause;

  /// Closed-segment duration sum (ms). Live tick uses this + `now -
  /// activeSegment.startedAt` (UI computes the second).
  final int accumulatedMs;

  final bool isStarting;
  final bool isClosing;
  final Object? lastError;

  bool get hasActiveSession => session?.isActive ?? false;
  bool get isRunning => activeSegment != null;

  TimeSessionState copyWith({
    TimeSession? session,
    bool clearSession = false,
    TimeSegment? activeSegment,
    bool clearActiveSegment = false,
    GeofenceZone? zone,
    bool? manualPause,
    int? accumulatedMs,
    bool? isStarting,
    bool? isClosing,
    Object? lastError,
    bool clearError = false,
  }) {
    return TimeSessionState(
      session: clearSession ? null : (session ?? this.session),
      activeSegment:
          clearActiveSegment ? null : (activeSegment ?? this.activeSegment),
      zone: zone ?? this.zone,
      manualPause: manualPause ?? this.manualPause,
      accumulatedMs: accumulatedMs ?? this.accumulatedMs,
      isStarting: isStarting ?? this.isStarting,
      isClosing: isClosing ?? this.isClosing,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Coordinates between the background location service, the geofence state
/// machine, the local repository, and the backend API. All segment edges are
/// produced here — never directly by the UI.
///
/// Concurrency model: every public mutator returns a Future and is serialised
/// via [_mutex] so we never have two segment edits racing.
class TimeSessionNotifier extends StateNotifier<TimeSessionState> {
  TimeSessionNotifier({
    required TimeSessionRepository repository,
    required String? workerUserId,
    required BackgroundLocationService backgroundService,
    required TimeEventsSync eventsSync,
    GeofenceStateMachine? stateMachine,
  })  : _repo = repository,
        _workerUserId = workerUserId,
        _backgroundService = backgroundService,
        _eventsSync = eventsSync,
        _sm = stateMachine ?? GeofenceStateMachine(),
        _testSm = stateMachine,
        super(const TimeSessionState()) {
    _restoreFromLocal();
    _sampleSub = _backgroundService.samples.listen(_onSample);
    _syncSub = _eventsSync.events.listen(_onSyncEvent);
    _serverPollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _pollServerRunningState(),
    );
  }

  final TimeSessionRepository _repo;
  final String? _workerUserId;
  final BackgroundLocationService _backgroundService;
  final TimeEventsSync _eventsSync;
  // Non-final so it can be recreated with the session's configured radius on
  // each session start. _testSm is injected by unit tests and never overridden.
  GeofenceStateMachine _sm;
  final GeofenceStateMachine? _testSm;

  StreamSubscription<LocationSample>? _sampleSub;
  StreamSubscription<TimeEventsSyncEvent>? _syncSub;
  PingBuffer? _pingBuffer;
  Timer? _serverPollTimer;

  /// Serialises mutators. A microtask queue rather than a real lock; good
  /// enough for the click-rate of pause/resume buttons.
  Future<void> _mutex = Future.value();

  Future<T> _serialize<T>(Future<T> Function() body) {
    final next = _mutex.then((_) => body());
    _mutex = next.then((_) => null, onError: (_) => null);
    return next;
  }

  // -------------------- public API --------------------

  /// Boots the cronómetro for [phaseId]. Reads current GPS, posts to backend
  /// (server holds the anchor), persists locally, and starts the foreground
  /// service. If a previous session for this worker is still ACTIVE the
  /// backend reuses it — idempotent on `clientEventId`.
  Future<void> startPhase(String phaseId) async {
    if (_workerUserId == null) {
      state = state.copyWith(lastError: const _NotAuthenticated());
      return;
    }
    if (state.isStarting) return;

    // If another phase is active in memory, try to auto-close ghost sessions
    // (phase deleted remotely) before blocking the user.
    if (state.hasActiveSession) {
      final existing = state.session;
      if (existing == null || existing.phaseId == phaseId) {
        // Same phase already active — idempotent
        return;
      }
      final closed = await _tryCloseGhostSession(existing);
      if (!closed) {
        state = state.copyWith(lastError: AnotherPhaseActiveException(existing.phaseId));
        return;
      }
      // Ghost closed — fall through to start the new phase
    }

    state = state.copyWith(isStarting: true, clearError: true);
    try {
      await _serialize(() => _startPhaseInner(phaseId));
    } catch (e) {
      state = state.copyWith(lastError: e);
    } finally {
      state = state.copyWith(isStarting: false);
    }
  }

  Future<void> _startPhaseInner(String phaseId) async {
    final workerUserId = _workerUserId;
    if (workerUserId == null) return;
    // Secondary guard: catches sessions that exist in the local DB but were not
    // in the in-memory state (e.g. written by another isolate or on first boot).
    final existing = await _repo.findActiveForWorker(workerUserId);
    if (existing != null && existing.phaseId != phaseId) {
      final closed = await _tryCloseGhostSession(existing);
      if (!closed) {
        state = state.copyWith(lastError: AnotherPhaseActiveException(existing.phaseId));
        return;
      }
    }

    final position = await _readCurrentPosition();
    if (position == null) {
      state = state.copyWith(lastError: const _LocationUnavailable());
      return;
    }

    final clientEventId = generateClientUuid();
    TimeSession? session;
    try {
      session = await _repo.api.startSession(
        phaseId: phaseId,
        workerUserId: workerUserId,
        clientEventId: clientEventId,
        currentLatitude: position.latitude,
        currentLongitude: position.longitude,
        currentAccuracyM: position.accuracy.isFinite ? position.accuracy : null,
        occurredAt: position.timestamp,
      );
    } catch (e) {
      state = state.copyWith(lastError: e);
      return;
    }

    await _repo.upsertSession(session);
    await _repo.replaceSegments(session.id, session.segments);

    // The backend always inserts a MANUAL_START segment when opening a fresh
    // session — capture it as the active one. If it reused an existing
    // session, the latest open segment (if any) is what we resume.
    final open = session.openSegment ??
        (session.segments.isNotEmpty ? session.segments.last : null);

    // Boot the background tracker with the anchor the server picked.
    await _backgroundService.startTrackingPhase(
      GeofenceTrackerConfig(
        phaseId: phaseId,
        sessionId: session.id,
        anchorLatitude: session.anchorLatitude,
        anchorLongitude: session.anchorLongitude,
        radiusM: session.anchorRadiusM,
      ),
    );

    _pingBuffer?.dispose();
    _pingBuffer = PingBuffer(
      sync: _eventsSync,
      sessionId: session.id,
      phaseId: phaseId,
    );

    // Recreate the SM with the radius the admin configured for this project.
    // Hysteresis: enter at 75 % of the radius, exit at 100 %.
    // Skip if a test-injected machine was provided (keeps tests deterministic).
    if (_testSm == null) {
      final r = session.anchorRadiusM.toDouble();
      _sm = GeofenceStateMachine(
        enterRadiusM: r * 0.75,
        exitRadiusM: r,
      );
    }

    // Seed the SM with the worker's actual position at start time so the first
    // GPS sample does not immediately trigger a spurious exit transition.
    final startDist = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      session.anchorLatitude,
      session.anchorLongitude,
    );
    final initialZone = startDist <= _sm.enterRadiusM
        ? GeofenceZone.insideStable
        : GeofenceZone.outsideStable;
    _sm.reset(initialZone: initialZone);

    state = state.copyWith(
      session: session,
      activeSegment: (open?.isOpen ?? false) ? open : null,
      clearActiveSegment: !(open?.isOpen ?? false),
      zone: initialZone,
      manualPause: false,
      accumulatedMs: session.closedDurationMs,
    );
  }

  /// User pressed "Pausar". Manual pause overrides any geofence ENTER until
  /// [manualResume] flips it off.
  Future<void> manualPause() => _serialize(() async {
        final session = state.session;
        if (session == null || !session.isActive) return;
        if (!state.isRunning) {
          // Nothing to pause — just set the bit so future geofence ENTERs
          // don't auto-start a segment.
          state = state.copyWith(manualPause: true);
          await _repo.upsertSession(session.copyWith(manualPause: true));
          return;
        }
        await _closeActiveSegment(reason: PhaseTimeSegmentReason.manualPause);
        state = state.copyWith(manualPause: true);
        await _repo.upsertSession(session.copyWith(manualPause: true));
      });

  /// User pressed "Retomar". If we're inside the geofence, opens a new
  /// segment immediately; otherwise just clears the manual flag and waits
  /// for the next ENTER transition from the state machine.
  Future<void> manualResume() => _serialize(() async {
        final session = state.session;
        if (session == null || !session.isActive) return;
        state = state.copyWith(manualPause: false);
        await _repo.upsertSession(session.copyWith(manualPause: false));
        if (state.zone == GeofenceZone.insideStable && !state.isRunning) {
          await _openSegment(
            reason: PhaseTimeSegmentReason.manualResume,
            latitude: null,
            longitude: null,
            accuracyM: null,
            occurredAt: DateTime.now().toUtc(),
          );
        }
      });

  /// User pressed "Concluir fase". Closes the open segment and the session,
  /// then stops the background service. The backend hook in
  /// `phases.service.ts` also closes any session when the phase status moves
  /// to `under_review` — both are idempotent.
  Future<void> stopPhase({
    PhaseTimeSegmentReason reason = PhaseTimeSegmentReason.phaseClosed,
  }) async {
    state = state.copyWith(isClosing: true);
    try {
      await _serialize(() => _stopPhaseInner(reason));
    } finally {
      state = state.copyWith(isClosing: false);
    }
  }

  Future<void> _stopPhaseInner(PhaseTimeSegmentReason reason) async {
    final session = state.session;
    if (session == null) return;

    if (state.isRunning) {
      await _closeActiveSegment(reason: reason);
    }

    // Drain any buffered pings before closing the session — they belong to
    // the pre-close trail and would otherwise be dropped at flush time.
    _pingBuffer?.flush();
    _pingBuffer?.dispose();
    _pingBuffer = null;

    final closeClientEventId = generateClientUuid();
    await _eventsSync.enqueueCloseSession(
      sessionId: session.id,
      phaseId: session.phaseId,
      clientEventId: closeClientEventId,
      reason: reason,
    );

    final closed = session.copyWith(
      status: PhaseTimeSessionStatus.closed,
      closedAt: DateTime.now().toUtc(),
    );
    await _repo.upsertSession(closed);
    await _backgroundService.stopTracking();

    state = state.copyWith(
      session: closed,
      clearActiveSegment: true,
      manualPause: false,
    );
  }

  // -------------------- background pipeline --------------------

  /// Each [LocationSample] from [BackgroundLocationService] is fed through the
  /// state machine and may yield a transition. Manual pause shields the
  /// session from auto-resume but **not** from auto-pause (if you leave the
  /// site we still close the open segment — there's no reason to keep an
  /// open segment running when you're physically away).
  ///
  /// Side-effects per sample:
  ///   1. Push to the [PingBuffer] for batched upload.
  ///   2. Feed the state machine; if a transition fires, also enqueue a
  ///      typed [GeofenceEventKind] event for the server's audit log.
  void _onSample(LocationSample sample) {
    final session = state.session;
    if (session == null || !session.isActive) return;
    if (session.id != _activeSessionId()) return;

    _pingBuffer?.add(LocationPingPayload(
      clientEventId: generateClientUuid(),
      capturedAt: sample.capturedAt,
      latitude: sample.latitude,
      longitude: sample.longitude,
      accuracyM: sample.accuracyM,
      altitudeM: sample.altitudeM,
      headingDeg: sample.headingDeg,
      speedMps: sample.speedMps,
      batteryPct: sample.batteryPct,
      activity: sample.activity,
      isForeground: sample.isForeground,
    ));

    final transition = _sm.feed(
      latitude: sample.latitude,
      longitude: sample.longitude,
      distanceToAnchorM: sample.distanceToAnchorM,
      accuracyM: sample.accuracyM,
      occurredAt: sample.capturedAt,
    );
    if (state.zone != _sm.currentZone) {
      state = state.copyWith(zone: _sm.currentZone);
    }
    if (transition == null) return;
    _serialize(() => _applyTransition(transition));
  }

  Future<void> _applyTransition(GeofenceTransition t) async {
    final session = state.session;
    if (session == null) return;

    // Always log the geofence event server-side (audit + ML). Segment edge
    // decisions are local; the server just sees the transition.
    unawaited(_eventsSync.enqueueGeofenceEvent(
      sessionId: session.id,
      phaseId: session.phaseId,
      event: GeofenceEventPayload(
        kind: t.kind,
        latitude: t.latitude,
        longitude: t.longitude,
        accuracyM: t.accuracyM,
        occurredAt: t.occurredAt,
        clientEventId: generateClientUuid(),
      ),
    ));

    if (t.isExit && state.isRunning) {
      await _closeActiveSegment(
        reason: PhaseTimeSegmentReason.geofenceExit,
        latitude: t.latitude,
        longitude: t.longitude,
        accuracyM: t.accuracyM,
        occurredAt: t.occurredAt,
      );
      return;
    }
    if (t.isEnter && !state.isRunning) {
      if (state.manualPause) return; // user explicitly paused — wait
      await _openSegment(
        reason: PhaseTimeSegmentReason.geofenceEnter,
        latitude: t.latitude,
        longitude: t.longitude,
        accuracyM: t.accuracyM,
        occurredAt: t.occurredAt,
      );
    }
  }

  /// Reconciles state when the queue successfully delivers an event. The
  /// open-segment case is the one that needs a state update: the server's
  /// uuid replaces the local tentative id, so [state.activeSegment.id] (and
  /// the cached segment list) must follow.
  void _onSyncEvent(TimeEventsSyncEvent event) {
    if (event.kind != TimeEventsSyncEventKind.segmentSynced) return;
    final session = state.session;
    if (session == null) return;
    if (event.sessionId != session.id) return;
    final server = event.serverSegment;
    final localId = event.localSegmentId;
    if (server == null || localId == null) return;
    if (server.id == localId) return; // nothing to remap

    final segments = [
      for (final s in session.segments)
        if (s.id == localId) server else s,
    ];
    final updated = session.copyWith(segments: segments);
    final newActive =
        state.activeSegment?.id == localId ? server : state.activeSegment;
    state = state.copyWith(
      session: updated,
      activeSegment: newActive,
      accumulatedMs: updated.closedDurationMs,
    );
  }

  /// Re-arms [BackgroundLocationService] for the locally restored session.
  /// Used by the M8 UI when the user confirms "continuar?" after a force-quit
  /// / device reboot. No-op if there is no active session.
  Future<void> resumeBackgroundTracking() async {
    final session = state.session;
    if (session == null || !session.isActive) return;
    await _backgroundService.startTrackingPhase(
      GeofenceTrackerConfig(
        phaseId: session.phaseId,
        sessionId: session.id,
        anchorLatitude: session.anchorLatitude,
        anchorLongitude: session.anchorLongitude,
        radiusM: session.anchorRadiusM,
      ),
    );
    _sm.reset();
  }

  /// Drains the iOS region-monitoring queue (events delivered while the app
  /// was suspended) and feeds them through the same transition handler.
  Future<void> drainIosPendingEvents() async {
    final pending = await _backgroundService.drainIosPendingGeofenceEvents();
    for (final ev in pending) {
      final session = state.session;
      if (session == null || session.id != ev.sessionId) continue;
      final kind = ev.kind.toUpperCase();
      if (kind == 'ENTER') {
        await _serialize(() => _applyTransition(GeofenceTransition(
              kind: GeofenceEventKind.enter,
              latitude: ev.latitude ?? session.anchorLatitude,
              longitude: ev.longitude ?? session.anchorLongitude,
              distanceToAnchorM: 0,
              accuracyM: ev.accuracyM,
              occurredAt: ev.occurredAt,
            )));
      } else if (kind == 'EXIT') {
        await _serialize(() => _applyTransition(GeofenceTransition(
              kind: GeofenceEventKind.exit,
              latitude: ev.latitude ?? session.anchorLatitude,
              longitude: ev.longitude ?? session.anchorLongitude,
              distanceToAnchorM: session.anchorRadiusM.toDouble(),
              accuracyM: ev.accuracyM,
              occurredAt: ev.occurredAt,
            )));
      }
      // DWELL / OUTSIDE_SAMPLE are pure telemetry — no segment edge.
    }
  }

  // -------------------- segment helpers --------------------

  Future<void> _openSegment({
    required PhaseTimeSegmentReason reason,
    required double? latitude,
    required double? longitude,
    required double? accuracyM,
    required DateTime occurredAt,
  }) async {
    final session = state.session;
    if (session == null) return;
    final clientEventId = generateClientUuid();

    // Optimistic local row with tentative id == clientEventId. The queue
    // patches this to the server-assigned uuid once the open delivers.
    final tentative = TimeSegment(
      id: clientEventId,
      sessionId: session.id,
      startedAt: occurredAt,
      startReason: reason,
      clientStartEventId: clientEventId,
      startLatitude: latitude,
      startLongitude: longitude,
      startAccuracyM: accuracyM,
    );

    await _repo.upsertSegment(tentative);
    final segments = [...session.segments, tentative];
    final updated = session.copyWith(segments: segments);
    await _repo.upsertSession(updated);

    await _eventsSync.enqueueOpenSegment(
      sessionId: session.id,
      phaseId: session.phaseId,
      clientEventId: clientEventId,
      reason: reason,
      occurredAt: occurredAt,
      latitude: latitude,
      longitude: longitude,
      accuracyM: accuracyM,
    );

    state = state.copyWith(
      session: updated,
      activeSegment: tentative,
      accumulatedMs: updated.closedDurationMs,
      clearError: true,
    );
  }

  Future<void> _closeActiveSegment({
    required PhaseTimeSegmentReason reason,
    double? latitude,
    double? longitude,
    double? accuracyM,
    DateTime? occurredAt,
  }) async {
    final session = state.session;
    final active = state.activeSegment;
    if (session == null || active == null) return;

    final at = occurredAt ?? DateTime.now().toUtc();
    final clientEventId = generateClientUuid();
    final durationMs = at.difference(active.startedAt).inMilliseconds;

    final closed = active.copyWith(
      endedAt: at,
      endReason: reason,
      durationMs: durationMs,
      endLatitude: latitude,
      endLongitude: longitude,
      endAccuracyM: accuracyM,
      clientEndEventId: clientEventId,
    );
    await _repo.upsertSegment(closed);

    final segments = [
      for (final s in session.segments)
        if (s.id == active.id) closed else s,
    ];
    final updated = session.copyWith(segments: segments);
    await _repo.upsertSession(updated);

    await _eventsSync.enqueueCloseSegment(
      sessionId: session.id,
      phaseId: session.phaseId,
      localSegmentId: active.id,
      clientEventId: clientEventId,
      reason: reason,
      occurredAt: at,
      latitude: latitude,
      longitude: longitude,
      accuracyM: accuracyM,
    );

    state = state.copyWith(
      session: updated,
      clearActiveSegment: true,
      accumulatedMs: updated.closedDurationMs,
      clearError: true,
    );
  }

  // -------------------- local restore + helpers --------------------

  /// Tries to close [existing] on the backend, then marks it CLOSED locally.
  /// Returns true if the session is now gone (backend 200 or 404, or any 4xx
  /// meaning it never existed). Returns false only on network/server errors
  /// where the session might still be genuinely active on the backend.
  Future<bool> _tryCloseGhostSession(TimeSession existing) async {
    bool canClose = false;
    try {
      await _repo.api.closeSession(sessionId: existing.id);
      canClose = true;
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? 0;
      // 404 = session/phase deleted; 409/422 = already closed — all safe to discard locally
      if (status == 404 || status == 409 || status == 422) canClose = true;
    } catch (_) {
      // unexpected error (network timeout, etc.) — leave ghost in place
    }
    if (canClose) {
      await _repo.closeSessionLocally(existing.id);
      if (state.session?.id == existing.id) {
        state = state.copyWith(
          clearSession: true,
          clearActiveSegment: true,
          accumulatedMs: 0,
        );
      }
    }
    return canClose;
  }

  Future<void> _restoreFromLocal() async {
    final workerUserId = _workerUserId;
    if (workerUserId == null) return;
    try {
      final session = await _repo.findActiveForWorker(workerUserId);
      if (session == null) return;
      final open = session.openSegment;
      state = state.copyWith(
        session: session,
        activeSegment: open,
        clearActiveSegment: open == null,
        manualPause: session.manualPause,
        zone: GeofenceZone.unknown,
        accumulatedMs: session.closedDurationMs,
      );
      // Recreate the ping buffer for the restored session so location
      // samples produced after boot land in batched uploads.
      _pingBuffer?.dispose();
      _pingBuffer = PingBuffer(
        sync: _eventsSync,
        sessionId: session.id,
        phaseId: session.phaseId,
      );
      // Re-seed the SM as soon as we have a fresh GPS reading.
      _sm.reset();
    } catch (e) {
      debugPrint('TimeSessionNotifier restore failed: $e');
    }
  }

  Future<Position?> _readCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  String? _activeSessionId() => state.session?.id;

  /// Polls the server to detect external pauses (e.g. admin reassigning this
  /// worker in dispatch while the timer is running). When the server reports
  /// `isRunning: false` but the local state still has an open segment, we
  /// clear the active segment and sync the accumulated time — the worker sees
  /// their timer pause without any user action required.
  Future<void> _pollServerRunningState() async {
    final session = state.session;
    if (session == null || !session.isActive || !state.isRunning) return;

    try {
      final summary = await _repo.api.getTimeSummary(phaseId: session.phaseId);
      if (summary.isRunning) return;

      // Server says paused but we think we're running — sync locally.
      await _serialize(() async {
        if (!state.isRunning) return; // already handled by another path
        final active = state.activeSegment;
        if (active == null) return;

        final now = DateTime.now().toUtc();
        final durationMs = now.difference(active.startedAt).inMilliseconds;
        final closed = active.copyWith(
          endedAt: now,
          endReason: PhaseTimeSegmentReason.assignmentRemoved,
          durationMs: durationMs,
          clientEndEventId: 'server-sync-${active.id}',
        );
        await _repo.upsertSegment(closed);

        final segments = [
          for (final s in session.segments)
            if (s.id == active.id) closed else s,
        ];
        final updated = session.copyWith(segments: segments);
        await _repo.upsertSession(updated);

        state = state.copyWith(
          session: updated,
          clearActiveSegment: true,
          accumulatedMs: summary.totalActiveMs,
          manualPause: true,
          clearError: true,
        );
      });
    } catch (_) {
      // Network errors are normal (offline). Ignore.
    }
  }

  @override
  void dispose() {
    _sampleSub?.cancel();
    _syncSub?.cancel();
    _pingBuffer?.dispose();
    _pingBuffer = null;
    _serverPollTimer?.cancel();
    _serverPollTimer = null;
    super.dispose();
  }
}

class _NotAuthenticated implements Exception {
  const _NotAuthenticated();
  @override
  String toString() => 'Não autenticado';
}

class _LocationUnavailable implements Exception {
  const _LocationUnavailable();
  @override
  String toString() => 'Localização atual indisponível';
}

class AnotherPhaseActiveException implements Exception {
  const AnotherPhaseActiveException(this.activePhaseId);
  final String activePhaseId;
  @override
  String toString() => 'Outra fase já está em execução: $activePhaseId';
}

final timeSessionNotifierProvider =
    StateNotifierProvider<TimeSessionNotifier, TimeSessionState>((ref) {
  final user = ref.watch(currentUserProvider);
  return TimeSessionNotifier(
    repository: ref.watch(timeSessionRepositoryProvider),
    workerUserId: user?.id,
    backgroundService: BackgroundLocationService.instance,
    eventsSync: ref.watch(timeEventsSyncProvider),
  );
});
