import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../api/api_client.dart';
import '../api/api_endpoints.dart';

final workerLocationTrackerProvider = Provider<WorkerLocationTracker>((ref) {
  final tracker = WorkerLocationTracker(ref.read(apiClientProvider));
  ref.onDispose(tracker.dispose);
  return tracker;
});

class WorkerLocationTracker {
  WorkerLocationTracker(this._apiClient);

  final ApiClient _apiClient;
  Timer? _timer;
  bool _sending = false;

  Future<void> start() async {
    if (_timer != null) return;
    await _sendCurrentLocation();
    _timer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _sendCurrentLocation(),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> refreshNow() async {
    await _sendCurrentLocation();
  }

  Future<void> _sendCurrentLocation() async {
    if (_sending) return;
    _sending = true;
    try {
      if (!await _ensurePermission()) return;
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      await _apiClient.dio.patch(
        ApiEndpoints.workerMyLocation,
        data: {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
        },
      );
    } catch (_) {
      // Silent fail: location can be temporarily unavailable.
    } finally {
      _sending = false;
    }
  }

  Future<bool> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;

    final status = await Permission.locationWhenInUse.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied || status.isRestricted) return false;

    final requested = await Permission.locationWhenInUse.request();
    return requested.isGranted;
  }

  void dispose() {
    stop();
  }
}
