import 'time_segment.dart';

/// Espelho de `PhaseTimeSessionStatus` no backend.
enum PhaseTimeSessionStatus {
  active('ACTIVE'),
  closed('CLOSED'),
  abandoned('ABANDONED');

  const PhaseTimeSessionStatus(this.wire);
  final String wire;

  static PhaseTimeSessionStatus fromWire(String wire) {
    for (final s in PhaseTimeSessionStatus.values) {
      if (s.wire == wire) return s;
    }
    throw ArgumentError('Unknown session status: $wire');
  }
}

/// Local mirror of `PhaseTimeSession`. The `manualPause` bit is **client-only**
/// — the backend doesn't store it. It's needed locally so the state machine
/// can keep ignoring geofence transitions across a force-quit/restart.
class TimeSession {
  TimeSession({
    required this.id,
    required this.phaseId,
    required this.workerUserId,
    required this.anchorLatitude,
    required this.anchorLongitude,
    required this.anchorRadiusM,
    required this.status,
    required this.openedAt,
    this.closedAt,
    this.manualPause = false,
    this.segments = const [],
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id;
  final String phaseId;
  final String workerUserId;
  final double anchorLatitude;
  final double anchorLongitude;
  final int anchorRadiusM;
  final PhaseTimeSessionStatus status;
  final DateTime openedAt;
  final DateTime? closedAt;
  final bool manualPause;

  /// Local cache of segments — not always populated. The repository uses a
  /// separate query when the full list is needed.
  final List<TimeSegment> segments;

  final DateTime updatedAt;

  TimeSegment? get openSegment {
    for (final s in segments) {
      if (s.isOpen) return s;
    }
    return null;
  }

  bool get isActive => status == PhaseTimeSessionStatus.active;

  /// Sum of all closed segment durations (ms). Excludes the open segment —
  /// callers compute the live tick on top using [openSegment.startedAt].
  int get closedDurationMs {
    var total = 0;
    for (final s in segments) {
      if (s.endedAt != null) {
        total += s.durationMs ??
            s.endedAt!.difference(s.startedAt).inMilliseconds;
      }
    }
    return total;
  }

  TimeSession copyWith({
    PhaseTimeSessionStatus? status,
    DateTime? closedAt,
    bool? manualPause,
    List<TimeSegment>? segments,
    DateTime? updatedAt,
  }) {
    return TimeSession(
      id: id,
      phaseId: phaseId,
      workerUserId: workerUserId,
      anchorLatitude: anchorLatitude,
      anchorLongitude: anchorLongitude,
      anchorRadiusM: anchorRadiusM,
      status: status ?? this.status,
      openedAt: openedAt,
      closedAt: closedAt ?? this.closedAt,
      manualPause: manualPause ?? this.manualPause,
      segments: segments ?? this.segments,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
    );
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'phase_id': phaseId,
        'worker_user_id': workerUserId,
        'anchor_latitude': anchorLatitude,
        'anchor_longitude': anchorLongitude,
        'anchor_radius_m': anchorRadiusM,
        'status': status.wire,
        'manual_pause': manualPause ? 1 : 0,
        'opened_at': openedAt.toUtc().millisecondsSinceEpoch,
        'closed_at': closedAt?.toUtc().millisecondsSinceEpoch,
        'updated_at': updatedAt.toUtc().millisecondsSinceEpoch,
      };

  factory TimeSession.fromRow(
    Map<String, Object?> row, {
    List<TimeSegment> segments = const [],
  }) {
    return TimeSession(
      id: row['id'] as String,
      phaseId: row['phase_id'] as String,
      workerUserId: row['worker_user_id'] as String,
      anchorLatitude: (row['anchor_latitude'] as num).toDouble(),
      anchorLongitude: (row['anchor_longitude'] as num).toDouble(),
      anchorRadiusM: (row['anchor_radius_m'] as num).toInt(),
      status: PhaseTimeSessionStatus.fromWire(row['status'] as String),
      manualPause: (row['manual_pause'] as int? ?? 0) == 1,
      openedAt: DateTime.fromMillisecondsSinceEpoch(
        row['opened_at'] as int,
        isUtc: true,
      ),
      closedAt: row['closed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['closed_at'] as int, isUtc: true)
          : null,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row['updated_at'] as int,
        isUtc: true,
      ),
      segments: segments,
    );
  }

  factory TimeSession.fromServerJson(
    Map<String, dynamic> json, {
    required String workerUserId,
  }) {
    final segments = (json['segments'] as List<dynamic>? ?? [])
        .map((s) => TimeSegment.fromServerJson(s as Map<String, dynamic>))
        .toList();
    return TimeSession(
      id: json['id'] as String,
      phaseId: json['phaseId'] as String,
      workerUserId: workerUserId,
      anchorLatitude: (json['anchorLatitude'] as num).toDouble(),
      anchorLongitude: (json['anchorLongitude'] as num).toDouble(),
      anchorRadiusM: (json['anchorRadiusM'] as num).toInt(),
      status: PhaseTimeSessionStatus.fromWire(json['status'] as String),
      openedAt: DateTime.parse(json['openedAt'] as String).toUtc(),
      closedAt: json['closedAt'] != null
          ? DateTime.parse(json['closedAt'] as String).toUtc()
          : null,
      segments: segments,
    );
  }
}
