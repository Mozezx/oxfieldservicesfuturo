import 'package:flutter_test/flutter_test.dart';

import 'package:ox_app_worker/core/sync/time_events_sync.dart';
import 'package:ox_app_worker/features/execution/time/models/client_event.dart';
import 'package:ox_app_worker/features/execution/time/repositories/time_api_client.dart';

/// Stand-in for [TimeEventsSync] that records every batch enqueue but never
/// touches sqflite. The PingBuffer only uses the [enqueueLocationPingsBatch]
/// surface so we don't need to mock the rest of the API.
class _CapturingSync implements TimeEventsSync {
  final List<List<LocationPingPayload>> batches = [];

  @override
  Future<void> enqueueLocationPingsBatch({
    required String sessionId,
    required String phaseId,
    required String batchClientEventId,
    required List<LocationPingPayload> pings,
  }) async {
    batches.add(List<LocationPingPayload>.from(pings));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnsupportedError(
      '_CapturingSync only implements enqueueLocationPingsBatch; called ${invocation.memberName}',
    );
  }
}

LocationPingPayload _ping([int i = 0]) {
  return LocationPingPayload(
    clientEventId: generateClientUuid(),
    capturedAt: DateTime.utc(2026, 1, 1).add(Duration(seconds: i)),
    latitude: 41.0,
    longitude: -8.0,
  );
}

void main() {
  test('flushes immediately when buffer hits maxSize', () async {
    final sync = _CapturingSync();
    final buf = PingBuffer(
      sync: sync,
      sessionId: 's1',
      phaseId: 'p1',
      maxSize: 3,
      maxAge: const Duration(seconds: 60),
    );
    buf.add(_ping(0));
    buf.add(_ping(1));
    expect(sync.batches, isEmpty);
    buf.add(_ping(2));
    // enqueue is async, but unawaited — let microtasks settle
    await Future<void>.delayed(Duration.zero);
    expect(sync.batches, hasLength(1));
    expect(sync.batches.first, hasLength(3));
  });

  test('flushes after maxAge expires', () async {
    final sync = _CapturingSync();
    final buf = PingBuffer(
      sync: sync,
      sessionId: 's1',
      phaseId: 'p1',
      maxSize: 50,
      maxAge: const Duration(milliseconds: 60),
    );
    buf.add(_ping(0));
    buf.add(_ping(1));
    expect(sync.batches, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(sync.batches, hasLength(1));
    expect(sync.batches.first, hasLength(2));
  });

  test('manual flush drains a partial buffer', () async {
    final sync = _CapturingSync();
    final buf = PingBuffer(
      sync: sync,
      sessionId: 's1',
      phaseId: 'p1',
      maxSize: 50,
      maxAge: const Duration(seconds: 60),
    );
    buf.add(_ping(0));
    buf.flush();
    await Future<void>.delayed(Duration.zero);
    expect(sync.batches, hasLength(1));
    expect(sync.batches.first, hasLength(1));
  });

  test('flush on empty buffer is a no-op', () async {
    final sync = _CapturingSync();
    final buf = PingBuffer(
      sync: sync,
      sessionId: 's1',
      phaseId: 'p1',
    );
    buf.flush();
    await Future<void>.delayed(Duration.zero);
    expect(sync.batches, isEmpty);
  });

  test('dispose drains buffered pings exactly once', () async {
    final sync = _CapturingSync();
    final buf = PingBuffer(
      sync: sync,
      sessionId: 's1',
      phaseId: 'p1',
      maxSize: 50,
      maxAge: const Duration(seconds: 60),
    );
    buf.add(_ping(0));
    buf.add(_ping(1));
    buf.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(sync.batches, hasLength(1));
    expect(sync.batches.first, hasLength(2));
  });
}
