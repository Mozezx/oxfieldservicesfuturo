import '../models/geofence_state.dart';

/// Histerese-based geofence classifier with debounce. Eats `LocationSample`s
/// (distance-to-anchor pre-computed by the background service) and emits a
/// [GeofenceTransition] only when the worker crosses a stable boundary.
///
/// Design (see PHASE_TIME_TRACKING_PLAN.md §M6):
///   - enterRadiusM (default 150m): cross **inward** below this to enter.
///   - exitRadiusM  (default 200m): cross **outward** above this to exit.
///   - Between the two radii: dead-zone → keep the last stable zone.
///   - Low-accuracy samples (accuracyM > [maxAccuracyM]) are recorded but
///     ignored for state transitions — typical of indoor GPS jitter.
///   - A transition is suppressed if it arrives within [debounce] of the
///     previous one (eliminates flicker through tunnels, elevators, etc.).
///
/// The SM has no IO and no Riverpod dependency, which makes it easy to unit
/// test (see `time_session_geofence_state_machine_test.dart`).
class GeofenceStateMachine {
  GeofenceStateMachine({
    this.enterRadiusM = 150,
    this.exitRadiusM = 200,
    this.debounce = const Duration(seconds: 30),
    this.maxAccuracyM = 100,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()) {
    assert(enterRadiusM < exitRadiusM,
        'enterRadiusM must be strictly less than exitRadiusM for hysteresis');
  }

  final double enterRadiusM;
  final double exitRadiusM;
  final Duration debounce;
  final double maxAccuracyM;
  final DateTime Function() _clock;

  GeofenceZone _zone = GeofenceZone.unknown;
  DateTime? _lastTransitionAt;

  GeofenceZone get currentZone => _zone;

  /// Resets the machine. Use when starting a new session — leftover state
  /// from a previous session has no meaning at a new anchor.
  void reset({GeofenceZone initialZone = GeofenceZone.unknown}) {
    _zone = initialZone;
    _lastTransitionAt = null;
  }

  /// Manually advance the machine — used by integrations that already know
  /// the device is inside the geofence at startup (e.g. iOS region monitor
  /// initial trigger).
  void seedZone(GeofenceZone zone) {
    _zone = zone;
    _lastTransitionAt = _clock();
  }

  /// Feeds a sample. Returns a [GeofenceTransition] if (and only if) the
  /// sample causes a stable zone change; `null` otherwise. The caller is
  /// responsible for forwarding the transition to the notifier and persisting
  /// the resulting segment edge.
  GeofenceTransition? feed({
    required double latitude,
    required double longitude,
    required double distanceToAnchorM,
    required DateTime occurredAt,
    double? accuracyM,
  }) {
    // Untrustworthy fix — keep current zone, but don't reject the call: the
    // caller may still want to record the raw ping for ML purposes.
    if (accuracyM != null && accuracyM > maxAccuracyM) {
      return null;
    }

    final newZone = _classify(distanceToAnchorM);
    if (newZone == _zone) return null;

    // Debounce: ignore transitions that follow another within `debounce`.
    // The `unknown → stable` first classification always passes — there is
    // no prior transition to debounce against.
    final now = _clock();
    if (_lastTransitionAt != null &&
        now.difference(_lastTransitionAt!) < debounce &&
        _zone != GeofenceZone.unknown) {
      return null;
    }

    final previous = _zone;
    _zone = newZone;
    _lastTransitionAt = now;

    if (previous == GeofenceZone.insideStable &&
        newZone == GeofenceZone.outsideStable) {
      return GeofenceTransition(
        kind: GeofenceEventKind.exit,
        latitude: latitude,
        longitude: longitude,
        distanceToAnchorM: distanceToAnchorM,
        accuracyM: accuracyM,
        occurredAt: occurredAt,
      );
    }
    if (newZone == GeofenceZone.insideStable &&
        previous != GeofenceZone.insideStable) {
      return GeofenceTransition(
        kind: GeofenceEventKind.enter,
        latitude: latitude,
        longitude: longitude,
        distanceToAnchorM: distanceToAnchorM,
        accuracyM: accuracyM,
        occurredAt: occurredAt,
      );
    }
    // Only other transition possible is `unknown → outsideStable` — no segment
    // edge needed (the worker is starting outside the site, the notifier will
    // wait for them to enter before opening a geofence segment).
    return null;
  }

  GeofenceZone _classify(double distance) {
    if (distance <= enterRadiusM) return GeofenceZone.insideStable;
    if (distance >= exitRadiusM) return GeofenceZone.outsideStable;
    return _zone; // dead-zone → keep last stable
  }
}
