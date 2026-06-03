import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../models/geofence_state.dart';
import '../models/time_segment.dart';
import '../models/time_session.dart';

/// Thin wrapper over [ApiClient] dedicated to the `/time-tracking` endpoints
/// (see `ox-backend/src/modules/time-tracking/time-tracking.controller.ts`).
///
/// All methods do **direct HTTP** with whatever Dio gives us. In M6 the
/// notifier calls these inside a try/catch and tolerates failures (the
/// segments still exist locally). M7 will introduce a persistent retry queue
/// and route every event through it instead of calling here directly.
class TimeApiClient {
  TimeApiClient(this._api);

  final ApiClient _api;

  Dio get _dio => _api.dio;

  /// `POST /time-tracking/phases/:phaseId/sessions` — opens or recovers the
  /// active session for the authenticated worker. Backend is idempotent on
  /// [clientEventId].
  Future<TimeSession> startSession({
    required String phaseId,
    required String workerUserId,
    required String clientEventId,
    required double currentLatitude,
    required double currentLongitude,
    double? currentAccuracyM,
    required DateTime occurredAt,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.timeTrackingStartSession(phaseId),
      data: {
        'clientEventId': clientEventId,
        'currentLatitude': currentLatitude,
        'currentLongitude': currentLongitude,
        if (currentAccuracyM != null) 'currentAccuracyM': currentAccuracyM,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
      },
    );
    return TimeSession.fromServerJson(res.data!, workerUserId: workerUserId);
  }

  /// `POST /time-tracking/sessions/:sessionId/segments` — opens a new segment
  /// (omit [segmentId]) or closes an existing one (provide [segmentId]).
  /// Returns the raw segment payload as the backend echoes it.
  Future<TimeSegment> appendSegment({
    required String sessionId,
    required String clientEventId,
    required PhaseTimeSegmentReason reason,
    required DateTime occurredAt,
    String? segmentId,
    double? latitude,
    double? longitude,
    double? accuracyM,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      ApiEndpoints.timeTrackingAppendSegment(sessionId),
      data: {
        if (segmentId != null) 'segmentId': segmentId,
        'clientEventId': clientEventId,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        'reason': reason.wire,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (accuracyM != null) 'accuracyM': accuracyM,
      },
    );
    final body = res.data!;
    // Server response shape mirrors Prisma's `PhaseTimeSegment` but doesn't
    // include `sessionId` consistently — re-inject for our model.
    body['sessionId'] = body['sessionId'] ?? sessionId;
    return TimeSegment.fromServerJson(body);
  }

  /// `POST /time-tracking/sessions/:sessionId/geofence-events` — batch up to
  /// 50 events (server-side `@ArrayMaxSize(50)`).
  Future<void> postGeofenceEvents({
    required String sessionId,
    required List<GeofenceEventPayload> events,
  }) async {
    if (events.isEmpty) return;
    await _dio.post<void>(
      ApiEndpoints.timeTrackingGeofenceEvents(sessionId),
      data: {
        'events': events.map((e) => e.toJson()).toList(),
      },
    );
  }

  /// `POST /time-tracking/sessions/:sessionId/location-pings` — batch up to
  /// 200 pings (server-side `@ArrayMaxSize(200)`). Pure telemetry for ML.
  Future<void> postLocationPings({
    required String sessionId,
    required List<LocationPingPayload> pings,
  }) async {
    if (pings.isEmpty) return;
    await _dio.post<void>(
      ApiEndpoints.timeTrackingLocationPings(sessionId),
      data: {
        'pings': pings.map((p) => p.toJson()).toList(),
      },
    );
  }

  /// `POST /time-tracking/sessions/:sessionId/close` — graceful close from
  /// the worker side (e.g. user pressed "Concluir fase").
  Future<void> closeSession({
    required String sessionId,
    PhaseTimeSegmentReason reason = PhaseTimeSegmentReason.phaseClosed,
  }) async {
    await _dio.post<void>(
      ApiEndpoints.timeTrackingCloseSession(sessionId),
      data: {'reason': reason.wire},
    );
  }

  /// `GET /time-tracking/phases/:phaseId/time-summary` — lightweight server
  /// poll used to detect external pauses (e.g. admin reassigning the worker
  /// while the timer is running). Returns whether the server considers the
  /// session running and the current accumulated milliseconds.
  Future<TimeSummaryResult> getTimeSummary({required String phaseId}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiEndpoints.timeTrackingSummary(phaseId),
    );
    final data = res.data!;
    return TimeSummaryResult(
      isRunning: data['isRunning'] as bool? ?? false,
      totalActiveMs: (data['totalActiveMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class TimeSummaryResult {
  const TimeSummaryResult({required this.isRunning, required this.totalActiveMs});
  final bool isRunning;
  final int totalActiveMs;
}

/// Wire payload for a single location ping in the batch endpoint. Telemetry
/// only — the backend stores these in `location_pings` and does not derive
/// any state from them.
class LocationPingPayload {
  LocationPingPayload({
    required this.clientEventId,
    required this.capturedAt,
    required this.latitude,
    required this.longitude,
    this.accuracyM,
    this.altitudeM,
    this.headingDeg,
    this.speedMps,
    this.batteryPct,
    this.activity,
    this.isForeground,
  });

  final String clientEventId;
  final DateTime capturedAt;
  final double latitude;
  final double longitude;
  final double? accuracyM;
  final double? altitudeM;
  final double? headingDeg;
  final double? speedMps;
  final int? batteryPct;
  final String? activity;
  final bool? isForeground;

  Map<String, dynamic> toJson() => {
        'clientEventId': clientEventId,
        'capturedAt': capturedAt.toUtc().toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        if (accuracyM != null) 'accuracyM': accuracyM,
        if (altitudeM != null) 'altitudeM': altitudeM,
        if (headingDeg != null) 'headingDeg': headingDeg,
        if (speedMps != null) 'speedMps': speedMps,
        if (batteryPct != null) 'batteryPct': batteryPct,
        if (activity != null) 'activity': activity,
        if (isForeground != null) 'isForeground': isForeground,
      };

  factory LocationPingPayload.fromJson(Map<String, dynamic> json) {
    return LocationPingPayload(
      clientEventId: json['clientEventId'] as String,
      capturedAt: DateTime.parse(json['capturedAt'] as String).toUtc(),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracyM: (json['accuracyM'] as num?)?.toDouble(),
      altitudeM: (json['altitudeM'] as num?)?.toDouble(),
      headingDeg: (json['headingDeg'] as num?)?.toDouble(),
      speedMps: (json['speedMps'] as num?)?.toDouble(),
      batteryPct: (json['batteryPct'] as num?)?.toInt(),
      activity: json['activity'] as String?,
      isForeground: json['isForeground'] as bool?,
    );
  }
}

/// Wire payload for a single geofence event in the batch endpoint.
class GeofenceEventPayload {
  GeofenceEventPayload({
    required this.kind,
    required this.latitude,
    required this.longitude,
    required this.occurredAt,
    required this.clientEventId,
    this.accuracyM,
  });

  final GeofenceEventKind kind;
  final double latitude;
  final double longitude;
  final double? accuracyM;
  final DateTime occurredAt;
  final String clientEventId;

  Map<String, dynamic> toJson() => {
        'kind': kind.wire,
        'latitude': latitude,
        'longitude': longitude,
        if (accuracyM != null) 'accuracyM': accuracyM,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        'clientEventId': clientEventId,
      };

  factory GeofenceEventPayload.fromJson(Map<String, dynamic> json) {
    return GeofenceEventPayload(
      kind: GeofenceEventKind.fromWire(json['kind'] as String),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracyM: (json['accuracyM'] as num?)?.toDouble(),
      occurredAt: DateTime.parse(json['occurredAt'] as String).toUtc(),
      clientEventId: json['clientEventId'] as String,
    );
  }
}
