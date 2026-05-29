import 'package:geolocator/geolocator.dart';

/// DTO entre o isolate do background service e o foreground (notifier / state
/// machine). Construído a partir de [Position] e serializável como Map para
/// passar pelos canais `service.invoke` do flutter_background_service.
class LocationSample {
  LocationSample({
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
    required this.distanceToAnchorM,
    this.accuracyM,
    this.altitudeM,
    this.headingDeg,
    this.speedMps,
    this.batteryPct,
    this.activity,
    this.isForeground = true,
  });

  final double latitude;
  final double longitude;
  final DateTime capturedAt;

  /// Distância (m) ao anchor da sessão atual, já calculada no isolate.
  /// O foreground não precisa reaplicar Haversine.
  final double distanceToAnchorM;

  final double? accuracyM;
  final double? altitudeM;
  final double? headingDeg;
  final double? speedMps;
  final int? batteryPct;

  /// Activity hint do SO. Valores: still | walking | running | in_vehicle | unknown.
  final String? activity;

  /// True se o ping foi capturado com app em foreground.
  final bool isForeground;

  factory LocationSample.fromPosition(
    Position pos, {
    required double distanceToAnchorM,
    int? batteryPct,
    String? activity,
    bool isForeground = true,
  }) {
    return LocationSample(
      latitude: pos.latitude,
      longitude: pos.longitude,
      capturedAt: pos.timestamp,
      distanceToAnchorM: distanceToAnchorM,
      accuracyM: pos.accuracy.isFinite ? pos.accuracy : null,
      altitudeM: pos.altitude.isFinite ? pos.altitude : null,
      headingDeg: pos.heading.isFinite ? pos.heading : null,
      speedMps: pos.speed.isFinite ? pos.speed : null,
      batteryPct: batteryPct,
      activity: activity,
      isForeground: isForeground,
    );
  }

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'capturedAt': capturedAt.toUtc().toIso8601String(),
        'distanceToAnchorM': distanceToAnchorM,
        'accuracyM': accuracyM,
        'altitudeM': altitudeM,
        'headingDeg': headingDeg,
        'speedMps': speedMps,
        'batteryPct': batteryPct,
        'activity': activity,
        'isForeground': isForeground,
      };

  factory LocationSample.fromMap(Map<String, dynamic> map) {
    return LocationSample(
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      capturedAt: DateTime.parse(map['capturedAt'] as String),
      distanceToAnchorM: (map['distanceToAnchorM'] as num).toDouble(),
      accuracyM: (map['accuracyM'] as num?)?.toDouble(),
      altitudeM: (map['altitudeM'] as num?)?.toDouble(),
      headingDeg: (map['headingDeg'] as num?)?.toDouble(),
      speedMps: (map['speedMps'] as num?)?.toDouble(),
      batteryPct: map['batteryPct'] as int?,
      activity: map['activity'] as String?,
      isForeground: (map['isForeground'] as bool?) ?? true,
    );
  }
}

/// Snapshot da configuração de geofencing entregue ao isolate.
class GeofenceTrackerConfig {
  GeofenceTrackerConfig({
    required this.phaseId,
    required this.sessionId,
    required this.anchorLatitude,
    required this.anchorLongitude,
    required this.radiusM,
  });

  final String phaseId;
  final String sessionId;
  final double anchorLatitude;
  final double anchorLongitude;
  final int radiusM;

  Map<String, dynamic> toMap() => {
        'phaseId': phaseId,
        'sessionId': sessionId,
        'anchorLatitude': anchorLatitude,
        'anchorLongitude': anchorLongitude,
        'radiusM': radiusM,
      };

  factory GeofenceTrackerConfig.fromMap(Map<String, dynamic> map) {
    return GeofenceTrackerConfig(
      phaseId: map['phaseId'] as String,
      sessionId: map['sessionId'] as String,
      anchorLatitude: (map['anchorLatitude'] as num).toDouble(),
      anchorLongitude: (map['anchorLongitude'] as num).toDouble(),
      radiusM: map['radiusM'] as int,
    );
  }
}
