/// Espelho das enums do backend (`PhaseTimeSegmentReason` em
/// `ox-backend/prisma/schema.prisma`). Strings idênticas porque os endpoints
/// validam com `@IsEnum(PhaseTimeSegmentReason)`.
enum PhaseTimeSegmentReason {
  manualStart('MANUAL_START'),
  manualResume('MANUAL_RESUME'),
  geofenceEnter('GEOFENCE_ENTER'),
  manualPause('MANUAL_PAUSE'),
  geofenceExit('GEOFENCE_EXIT'),
  appTerminated('APP_TERMINATED'),
  phaseClosed('PHASE_CLOSED'),
  assignmentRemoved('ASSIGNMENT_REMOVED');

  const PhaseTimeSegmentReason(this.wire);
  final String wire;

  bool get isStartReason => switch (this) {
        PhaseTimeSegmentReason.manualStart => true,
        PhaseTimeSegmentReason.manualResume => true,
        PhaseTimeSegmentReason.geofenceEnter => true,
        _ => false,
      };

  bool get isEndReason => !isStartReason;

  static PhaseTimeSegmentReason fromWire(String wire) {
    for (final r in PhaseTimeSegmentReason.values) {
      if (r.wire == wire) return r;
    }
    throw ArgumentError('Unknown segment reason: $wire');
  }
}

/// Local mirror of `PhaseTimeSegment` (backend Prisma model). Persisted in
/// `phase_time_segments` (sqflite) so a force-quit / reboot can rebuild the
/// active-session state without a round-trip.
class TimeSegment {
  TimeSegment({
    required this.id,
    required this.sessionId,
    required this.startedAt,
    required this.startReason,
    required this.clientStartEventId,
    this.endedAt,
    this.endReason,
    this.durationMs,
    this.startLatitude,
    this.startLongitude,
    this.startAccuracyM,
    this.endLatitude,
    this.endLongitude,
    this.endAccuracyM,
    this.clientEndEventId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  /// Server-generated UUID. The client also writes the segment locally with
  /// the same id once the backend responds. Until then, a temporary uuid is
  /// minted and replaced on confirmation (kept stable via the unique
  /// `clientStartEventId`).
  final String id;
  final String sessionId;

  final DateTime startedAt;
  final PhaseTimeSegmentReason startReason;
  final String clientStartEventId;

  final DateTime? endedAt;
  final PhaseTimeSegmentReason? endReason;
  final int? durationMs;

  final double? startLatitude;
  final double? startLongitude;
  final double? startAccuracyM;
  final double? endLatitude;
  final double? endLongitude;
  final double? endAccuracyM;
  final String? clientEndEventId;

  final DateTime createdAt;

  bool get isOpen => endedAt == null;

  TimeSegment copyWith({
    DateTime? endedAt,
    PhaseTimeSegmentReason? endReason,
    int? durationMs,
    double? endLatitude,
    double? endLongitude,
    double? endAccuracyM,
    String? clientEndEventId,
  }) {
    return TimeSegment(
      id: id,
      sessionId: sessionId,
      startedAt: startedAt,
      startReason: startReason,
      clientStartEventId: clientStartEventId,
      endedAt: endedAt ?? this.endedAt,
      endReason: endReason ?? this.endReason,
      durationMs: durationMs ?? this.durationMs,
      startLatitude: startLatitude,
      startLongitude: startLongitude,
      startAccuracyM: startAccuracyM,
      endLatitude: endLatitude ?? this.endLatitude,
      endLongitude: endLongitude ?? this.endLongitude,
      endAccuracyM: endAccuracyM ?? this.endAccuracyM,
      clientEndEventId: clientEndEventId ?? this.clientEndEventId,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'session_id': sessionId,
        'started_at': startedAt.toUtc().millisecondsSinceEpoch,
        'start_reason': startReason.wire,
        'ended_at': endedAt?.toUtc().millisecondsSinceEpoch,
        'end_reason': endReason?.wire,
        'duration_ms': durationMs,
        'start_latitude': startLatitude,
        'start_longitude': startLongitude,
        'start_accuracy_m': startAccuracyM,
        'end_latitude': endLatitude,
        'end_longitude': endLongitude,
        'end_accuracy_m': endAccuracyM,
        'client_start_event_id': clientStartEventId,
        'client_end_event_id': clientEndEventId,
        'created_at': createdAt.toUtc().millisecondsSinceEpoch,
      };

  factory TimeSegment.fromRow(Map<String, Object?> row) {
    return TimeSegment(
      id: row['id'] as String,
      sessionId: row['session_id'] as String,
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        row['started_at'] as int,
        isUtc: true,
      ),
      startReason: PhaseTimeSegmentReason.fromWire(row['start_reason'] as String),
      clientStartEventId: row['client_start_event_id'] as String,
      endedAt: row['ended_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['ended_at'] as int, isUtc: true)
          : null,
      endReason: row['end_reason'] != null
          ? PhaseTimeSegmentReason.fromWire(row['end_reason'] as String)
          : null,
      durationMs: row['duration_ms'] as int?,
      startLatitude: (row['start_latitude'] as num?)?.toDouble(),
      startLongitude: (row['start_longitude'] as num?)?.toDouble(),
      startAccuracyM: (row['start_accuracy_m'] as num?)?.toDouble(),
      endLatitude: (row['end_latitude'] as num?)?.toDouble(),
      endLongitude: (row['end_longitude'] as num?)?.toDouble(),
      endAccuracyM: (row['end_accuracy_m'] as num?)?.toDouble(),
      clientEndEventId: row['client_end_event_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at'] as int,
        isUtc: true,
      ),
    );
  }

  factory TimeSegment.fromServerJson(Map<String, dynamic> json) {
    return TimeSegment(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
      startReason: PhaseTimeSegmentReason.fromWire(json['startReason'] as String),
      clientStartEventId: json['clientStartEventId'] as String,
      endedAt: json['endedAt'] != null
          ? DateTime.parse(json['endedAt'] as String).toUtc()
          : null,
      endReason: json['endReason'] != null
          ? PhaseTimeSegmentReason.fromWire(json['endReason'] as String)
          : null,
      durationMs: (json['durationMs'] as num?)?.toInt(),
      startLatitude: (json['startLatitude'] as num?)?.toDouble(),
      startLongitude: (json['startLongitude'] as num?)?.toDouble(),
      startAccuracyM: (json['startAccuracyM'] as num?)?.toDouble(),
      endLatitude: (json['endLatitude'] as num?)?.toDouble(),
      endLongitude: (json['endLongitude'] as num?)?.toDouble(),
      endAccuracyM: (json['endAccuracyM'] as num?)?.toDouble(),
      clientEndEventId: json['clientEndEventId'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String).toUtc()
          : DateTime.now().toUtc(),
    );
  }
}
