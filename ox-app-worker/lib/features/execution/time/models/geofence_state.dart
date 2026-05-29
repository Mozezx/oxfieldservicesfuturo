/// Estado discreto da máquina de histerese. `unknown` é o ponto de partida
/// antes da primeira amostra GPS chegar. Note-se que entre `enterRadius` e
/// `exitRadius` o ponto fica numa zona morta — a SM mantém o último estado
/// estável, eliminando o flicker típico de GPS na borda.
enum GeofenceZone {
  insideStable,
  outsideStable,
  unknown,
}

/// Espelho de `GeofenceEventKind` no backend.
enum GeofenceEventKind {
  enter('ENTER'),
  exit('EXIT'),
  dwell('DWELL'),
  outsideSample('OUTSIDE_SAMPLE');

  const GeofenceEventKind(this.wire);
  final String wire;

  static GeofenceEventKind fromWire(String wire) {
    for (final k in GeofenceEventKind.values) {
      if (k.wire == wire) return k;
    }
    throw ArgumentError('Unknown geofence kind: $wire');
  }
}

/// Transition emitted by the state machine. Wraps the position and the
/// timestamp the SM observed the transition. `kind` is always [enter] or
/// [exit] — `dwell` / `outsideSample` are produced by the iOS region monitor
/// and don't go through the SM.
class GeofenceTransition {
  GeofenceTransition({
    required this.kind,
    required this.latitude,
    required this.longitude,
    required this.distanceToAnchorM,
    required this.occurredAt,
    this.accuracyM,
  });

  final GeofenceEventKind kind;
  final double latitude;
  final double longitude;
  final double distanceToAnchorM;
  final double? accuracyM;
  final DateTime occurredAt;

  bool get isEnter => kind == GeofenceEventKind.enter;
  bool get isExit => kind == GeofenceEventKind.exit;
}
