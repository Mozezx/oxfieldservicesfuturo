import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';

import 'ios_geofence_monitor.dart';
import 'models/location_sample.dart';

/// Wrapper sobre [FlutterBackgroundService] dedicado ao cronómetro de fase.
///
/// Responsabilidades:
/// 1. Inicializar o foreground service com canal de notificação dedicado.
/// 2. Iniciar/parar o tracking de uma fase com config de geofence.
/// 3. Expor um [Stream] de [LocationSample] que o foreground consome para
///    alimentar a máquina de estados (M6) e a fila offline (M7).
///
/// O isolate em background recebe posições do `geolocator`, calcula a distância
/// ao anchor da sessão e devolve cada amostra ao isolate principal via
/// `service.invoke('sample', ...)`. Nenhuma decisão de pausa/retoma é tomada
/// aqui — isso é responsabilidade da `GeofenceStateMachine` em M6.
class BackgroundLocationService {
  BackgroundLocationService._();
  static final BackgroundLocationService instance = BackgroundLocationService._();

  static const String _notificationChannelId = 'ox_phase_timer';
  static const String _notificationChannelName = 'OX — Cronómetro de fase';
  static const int _foregroundNotificationId = 7401;

  static const String _eventConfigure = 'configure';
  static const String _eventStop = 'stop';
  static const String _eventSample = 'sample';
  static const String _eventPermissionLost = 'permission_lost';

  final FlutterBackgroundService _service = FlutterBackgroundService();
  final StreamController<LocationSample> _samples =
      StreamController<LocationSample>.broadcast();
  final StreamController<BackgroundLocationError> _errors =
      StreamController<BackgroundLocationError>.broadcast();

  StreamSubscription<Map<String, dynamic>?>? _sampleSub;
  StreamSubscription<Map<String, dynamic>?>? _errorSub;
  StreamSubscription<Position>? _iosForegroundSub;
  GeofenceTrackerConfig? _iosActiveConfig;
  final Battery _iosBattery = Battery();
  bool _initialized = false;

  Stream<LocationSample> get samples => _samples.stream;
  Stream<BackgroundLocationError> get errors => _errors.stream;

  /// iOS-only: drains any geofence transitions delivered to the background
  /// callback while the app was suspended. The state machine (M6) calls this
  /// on resume to replay missed ENTER/EXIT events. Returns an empty list on
  /// Android.
  Future<List<PendingGeofenceEvent>> drainIosPendingGeofenceEvents() {
    return IosGeofenceMonitor.instance.drainPendingEvents();
  }

  /// Inicializa o foreground service. Idempotente — chamar uma vez no boot.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (Platform.isAndroid) {
      await _ensureNotificationChannel();
      await _service.configure(
        androidConfiguration: AndroidConfiguration(
          onStart: _onServiceStart,
          isForegroundMode: true,
          autoStart: false,
          notificationChannelId: _notificationChannelId,
          initialNotificationTitle: 'OX — Cronómetro de fase',
          initialNotificationContent: 'A monitorizar geofence...',
          foregroundServiceNotificationId: _foregroundNotificationId,
          foregroundServiceTypes: [AndroidForegroundType.location],
        ),
        iosConfiguration: IosConfiguration(autoStart: false),
      );

      _sampleSub = _service.on(_eventSample).listen(_handleSampleFromIsolate);
      _errorSub = _service.on(_eventPermissionLost).listen((data) {
        _errors.add(BackgroundLocationError.permissionLost(
          message: data?['message'] as String? ?? 'permission revoked',
        ));
      });
    } else if (Platform.isIOS) {
      // iOS uses CLCircularRegion monitoring for background ENTER/EXIT and
      // a standard CLLocationManager stream while the app is foregrounded.
      await IosGeofenceMonitor.instance.initialize();
    }
  }

  Future<void> startTrackingPhase(GeofenceTrackerConfig config) async {
    if (!_initialized) {
      throw StateError('BackgroundLocationService.initialize() not called');
    }
    if (Platform.isAndroid) {
      final running = await _service.isRunning();
      if (!running) {
        await _service.startService();
      }
      _service.invoke(_eventConfigure, config.toMap());
    } else if (Platform.isIOS) {
      _iosActiveConfig = config;
      await IosGeofenceMonitor.instance.startMonitoring(config);
      await _startIosForegroundStream(config);
    }
  }

  Future<void> stopTracking() async {
    if (!_initialized) return;
    if (Platform.isAndroid) {
      _service.invoke(_eventStop);
    } else if (Platform.isIOS) {
      await _iosForegroundSub?.cancel();
      _iosForegroundSub = null;
      final cfg = _iosActiveConfig;
      _iosActiveConfig = null;
      if (cfg != null) {
        await IosGeofenceMonitor.instance.stopMonitoring(cfg.sessionId);
      }
    }
  }

  Future<bool> isRunning() async {
    if (Platform.isAndroid) return _service.isRunning();
    if (Platform.isIOS) return _iosActiveConfig != null;
    return false;
  }

  Future<void> dispose() async {
    await _sampleSub?.cancel();
    await _errorSub?.cancel();
    await _iosForegroundSub?.cancel();
    await _samples.close();
    await _errors.close();
  }

  /// Starts a high-frequency `CLLocationManager` stream that only runs while
  /// the app is foregrounded. iOS suspends this stream when the app is
  /// backgrounded — region monitoring (above) takes over there.
  Future<void> _startIosForegroundStream(GeofenceTrackerConfig cfg) async {
    await _iosForegroundSub?.cancel();
    _iosForegroundSub = Geolocator.getPositionStream(
      locationSettings: AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.fitness,
        distanceFilter: 10,
        pauseLocationUpdatesAutomatically: false,
        // Keep updates flowing in background while the app is still resident
        // (e.g. lock screen). When iOS suspends the process the OS stops
        // delivering and the region monitor takes over.
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      ),
    ).listen(
      (pos) async {
        final distance = Geolocator.distanceBetween(
          cfg.anchorLatitude,
          cfg.anchorLongitude,
          pos.latitude,
          pos.longitude,
        );
        int? batteryPct;
        try {
          batteryPct = await _iosBattery.batteryLevel;
        } catch (_) {
          batteryPct = null;
        }
        final sample = LocationSample.fromPosition(
          pos,
          distanceToAnchorM: distance,
          batteryPct: batteryPct,
          isForeground: true,
        );
        if (!_samples.isClosed) _samples.add(sample);
      },
      onError: (Object err) {
        _errors.add(BackgroundLocationError.permissionLost(
          message: err.toString(),
        ));
      },
    );
  }

  void _handleSampleFromIsolate(Map<String, dynamic>? data) {
    if (data == null) return;
    try {
      _samples.add(LocationSample.fromMap(data));
    } catch (e) {
      _errors.add(BackgroundLocationError.decode(message: '$e'));
    }
  }

  Future<void> _ensureNotificationChannel() async {
    final plugin = FlutterLocalNotificationsPlugin();
    final android =
        plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    const channel = AndroidNotificationChannel(
      _notificationChannelId,
      _notificationChannelName,
      description: 'Notificação persistente do cronómetro de fase',
      importance: Importance.low,
      enableVibration: false,
      playSound: false,
      showBadge: false,
    );
    await android.createNotificationChannel(channel);
  }
}

class BackgroundLocationError {
  BackgroundLocationError._(this.kind, this.message);

  final BackgroundLocationErrorKind kind;
  final String message;

  factory BackgroundLocationError.permissionLost({required String message}) =>
      BackgroundLocationError._(
        BackgroundLocationErrorKind.permissionLost,
        message,
      );

  factory BackgroundLocationError.decode({required String message}) =>
      BackgroundLocationError._(
        BackgroundLocationErrorKind.decode,
        message,
      );

  @override
  String toString() => 'BackgroundLocationError($kind, $message)';
}

enum BackgroundLocationErrorKind { permissionLost, decode }

// ============================================================================
// Isolate entrypoints
// ============================================================================

@pragma('vm:entry-point')
void _onServiceStart(ServiceInstance service) async {
  // Garantir que plugins funcionam neste isolate.
  DartPluginRegistrant.ensureInitialized();

  StreamSubscription<Position>? positionSub;
  GeofenceTrackerConfig? config;
  final battery = Battery();

  Future<void> teardown() async {
    await positionSub?.cancel();
    positionSub = null;
    if (service is AndroidServiceInstance) {
      await service.setAsBackgroundService();
    }
    await service.stopSelf();
  }

  service.on(BackgroundLocationService._eventConfigure).listen((data) async {
    if (data == null) return;
    config = GeofenceTrackerConfig.fromMap(Map<String, dynamic>.from(data));

    if (service is AndroidServiceInstance) {
      await service.setAsForegroundService();
      service.setForegroundNotificationInfo(
        title: 'OX — Cronómetro de fase ativo',
        content: 'A registrar tempo...',
      );
    }

    await positionSub?.cancel();
    positionSub = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        intervalDuration: const Duration(seconds: 15),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationText: 'A registrar tempo da fase...',
          notificationTitle: 'OX Field Services',
          enableWakeLock: true,
        ),
      ),
    ).listen(
      (pos) => _handlePosition(pos, config!, service, battery),
      onError: (Object err) {
        service.invoke(
          BackgroundLocationService._eventPermissionLost,
          {'message': err.toString()},
        );
      },
    );
  });

  service.on(BackgroundLocationService._eventStop).listen((_) async {
    await teardown();
  });
}

Future<void> _handlePosition(
  Position pos,
  GeofenceTrackerConfig cfg,
  ServiceInstance service,
  Battery battery,
) async {
  final distance = Geolocator.distanceBetween(
    cfg.anchorLatitude,
    cfg.anchorLongitude,
    pos.latitude,
    pos.longitude,
  );

  int? batteryPct;
  try {
    batteryPct = await battery.batteryLevel;
  } catch (_) {
    batteryPct = null;
  }

  final sample = LocationSample.fromPosition(
    pos,
    distanceToAnchorM: distance,
    batteryPct: batteryPct,
    isForeground: false,
  );

  service.invoke(BackgroundLocationService._eventSample, sample.toMap());
}
