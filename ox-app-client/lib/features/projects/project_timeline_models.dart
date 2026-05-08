class TimelineActor {
  const TimelineActor({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.role,
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final String role;

  factory TimelineActor.fromJson(Map<String, dynamic> json) => TimelineActor(
        id: json['id'] as String? ?? '',
        name: (json['name'] as String?)?.trim().isNotEmpty == true
            ? (json['name'] as String).trim()
            : '—',
        avatarUrl: json['avatarUrl'] as String?,
        role: json['role'] as String? ?? '',
      );
}

class TimelinePhaseRef {
  const TimelinePhaseRef({
    required this.id,
    required this.name,
    required this.order,
  });

  final String id;
  final String name;
  final int order;

  factory TimelinePhaseRef.fromJson(Map<String, dynamic> json) =>
      TimelinePhaseRef(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        order: (json['order'] as num?)?.toInt() ?? 0,
      );
}

class TimelineEvidenceRef {
  const TimelineEvidenceRef({
    required this.id,
    required this.fileUrl,
    this.annotationData,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String fileUrl;
  final Object? annotationData;
  final double? latitude;
  final double? longitude;

  factory TimelineEvidenceRef.fromJson(Map<String, dynamic> json) =>
      TimelineEvidenceRef(
        id: json['id'] as String? ?? '',
        fileUrl: json['fileUrl'] as String? ?? '',
        annotationData: json['annotationData'],
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );
}

/// Evento de `GET /projects/:id/timeline` (ver backend `TimelineEvent`).
class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.actor,
    required this.phase,
    this.comment,
    this.evidence,
    this.metadata = const {},
  });

  final String id;
  final String type;
  final DateTime timestamp;
  final TimelineActor actor;
  final TimelinePhaseRef phase;
  final String? comment;
  final TimelineEvidenceRef? evidence;
  final Map<String, dynamic> metadata;

  factory TimelineEvent.fromJson(Map<String, dynamic> json) {
    final metaRaw = json['metadata'];
    return TimelineEvent(
      id: json['id'] as String,
      type: json['type'] as String,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      actor: TimelineActor.fromJson(
        (json['actor'] as Map<String, dynamic>?) ?? const {},
      ),
      phase: TimelinePhaseRef.fromJson(
        (json['phase'] as Map<String, dynamic>?) ?? const {},
      ),
      comment: json['comment'] as String?,
      evidence: json['evidence'] != null
          ? TimelineEvidenceRef.fromJson(
              json['evidence'] as Map<String, dynamic>,
            )
          : null,
      metadata: metaRaw is Map<String, dynamic>
          ? Map<String, dynamic>.from(metaRaw)
          : {},
    );
  }

  String? get mimeType => metadata['mimeType'] as String?;
}
