import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/location_sample.dart';

/// Region-monitoring layer for iOS phase time tracking (M5).
///
/// iOS suspends the app aggressively. To detect when a worker leaves or
/// returns to the site we register a `CLCircularRegion` via `native_geofence`.
/// The OS wakes the app for ~10 seconds and fires our callback even if the
/// process was terminated.
///
/// The callback runs in a **separate isolate** (no access to the foreground
/// singletons), so each event is persisted to SharedPreferences as a JSON
/// blob. The foreground isolate calls [drainPendingEvents] on resume to
/// surface the queued transitions to the state machine (M6).
///
/// Android uses [BackgroundLocationService] with a foreground service and the
/// `geolocator` position stream — this monitor is a no-op on Android.
class IosGeofenceMonitor {
  IosGeofenceMonitor._();
  static final IosGeofenceMonitor instance = IosGeofenceMonitor._();

  static const String _prefsKey = 'ox.ios_geofence.pending_events_v1';

  bool _initialized = false;

  /// One-shot initialization. Safe to call on any platform — only takes effect
  /// on iOS where region monitoring is supported.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (!Platform.isIOS) return;
    await NativeGeofenceManager.instance.initialize();
  }

  /// Registers (or replaces) the region for [config]. The callback fires on
  /// ENTER/EXIT/DWELL even when the app is suspended.
  Future<void> startMonitoring(GeofenceTrackerConfig config) async {
    if (!Platform.isIOS) return;
    await initialize();

    final geofence = Geofence(
      id: config.sessionId,
      location: Location(
        latitude: config.anchorLatitude,
        longitude: config.anchorLongitude,
      ),
      // iOS rejects circular regions below 100m radius silently. Floor it.
      radiusMeters: config.radiusM < 100 ? 100 : config.radiusM.toDouble(),
      triggers: const {
        GeofenceEvent.enter,
        GeofenceEvent.exit,
        GeofenceEvent.dwell,
      },
      iosSettings: const IosGeofenceSettings(initialTrigger: true),
      androidSettings: const AndroidGeofenceSettings(
        // Android already uses flutter_background_service for the same
        // session; these values are required by the API but unused in
        // practice. Mirror sensible iOS-friendly defaults.
        initialTriggers: {GeofenceEvent.enter},
        expiration: Duration(days: 7),
        loiteringDelay: Duration(minutes: 1),
        notificationResponsiveness: Duration(minutes: 1),
      ),
    );

    await NativeGeofenceManager.instance.createGeofence(
      geofence,
      onIosGeofenceTriggered,
    );
  }

  /// Removes the region for [sessionId]. Idempotent.
  Future<void> stopMonitoring(String sessionId) async {
    if (!Platform.isIOS) return;
    try {
      await NativeGeofenceManager.instance.removeGeofenceById(sessionId);
    } catch (_) {
      // Race: region may have already been cleared by the OS.
    }
  }

  /// Drains and returns every event accumulated by the background callback
  /// since the last call. Intended to be called by M6 on app resume.
  Future<List<PendingGeofenceEvent>> drainPendingEvents() async {
    if (!Platform.isIOS) return const [];
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_prefsKey) ?? const <String>[];
    if (raw.isEmpty) return const [];
    await prefs.remove(_prefsKey);
    final events = <PendingGeofenceEvent>[];
    for (final entry in raw) {
      try {
        final map = jsonDecode(entry) as Map<String, dynamic>;
        events.add(PendingGeofenceEvent.fromMap(map));
      } catch (_) {
        // Drop malformed entries silently — the queue must keep moving.
      }
    }
    return events;
  }
}

/// Event surfaced to the foreground after [IosGeofenceMonitor.drainPendingEvents].
class PendingGeofenceEvent {
  PendingGeofenceEvent({
    required this.sessionId,
    required this.kind,
    required this.occurredAt,
    this.latitude,
    this.longitude,
    this.accuracyM,
  });

  /// Same as the geofence id passed to [IosGeofenceMonitor.startMonitoring].
  final String sessionId;

  /// One of: `ENTER`, `EXIT`, `DWELL`.
  final String kind;

  final DateTime occurredAt;
  final double? latitude;
  final double? longitude;
  final double? accuracyM;

  Map<String, dynamic> toMap() => {
        'sessionId': sessionId,
        'kind': kind,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'accuracyM': accuracyM,
      };

  factory PendingGeofenceEvent.fromMap(Map<String, dynamic> map) {
    return PendingGeofenceEvent(
      sessionId: map['sessionId'] as String,
      kind: map['kind'] as String,
      occurredAt: DateTime.parse(map['occurredAt'] as String),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      accuracyM: (map['accuracyM'] as num?)?.toDouble(),
    );
  }
}

/// Background isolate entry point invoked by native_geofence when iOS reports
/// a region transition. Must be a top-level (or static) function annotated
/// with `vm:entry-point` so it survives tree-shaking and AOT compilation.
@pragma('vm:entry-point')
Future<void> onIosGeofenceTriggered(GeofenceCallbackParams params) async {
  // Plugins must be registered explicitly in spawned isolates.
  DartPluginRegistrant.ensureInitialized();

  try {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(IosGeofenceMonitor._prefsKey) ?? <String>[];

    final loc = params.location;
    for (final geofence in params.geofences) {
      final event = PendingGeofenceEvent(
        sessionId: geofence.id,
        kind: params.event.name.toUpperCase(),
        occurredAt: DateTime.now().toUtc(),
        latitude: loc?.latitude,
        longitude: loc?.longitude,
        accuracyM: null,
      );
      list.add(jsonEncode(event.toMap()));
    }

    await prefs.setStringList(IosGeofenceMonitor._prefsKey, list);
  } catch (e) {
    // Background isolate has nowhere to surface errors; swallow to avoid
    // crashing the OS-spawned callback.
    debugPrint('onIosGeofenceTriggered failed: $e');
  }
}
