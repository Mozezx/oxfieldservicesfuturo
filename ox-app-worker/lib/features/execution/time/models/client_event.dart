import 'dart:math';

/// Generates a v4 UUID using `Random.secure`. Avoids pulling the `uuid` package
/// for a single use-case. Format conforms to RFC 4122 §4.4 so the backend's
/// `@IsUUID()` validators accept it.
String generateClientUuid() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  // Version 4
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  // Variant 10x
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-'
      '${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}

/// Discriminates the time-tracking events the worker dispatches to the
/// backend. Used by the M7 offline queue (see [PHASE_TIME_TRACKING_PLAN.md])
/// — M6 only emits them directly via the API client, but the discriminator
/// is shared so M7 can plug in without touching call sites.
enum ClientEventKind {
  startSession,
  appendSegment,
  geofenceEvent,
  locationPingBatch,
  closeSession,
}

/// Envelope passed from notifier → repository → (M7) sync queue. Carries
/// everything needed to retry: idempotency id, endpoint hint, JSON payload,
/// and the originating phase/session ids so the queue can index it.
class ClientTimeEvent {
  ClientTimeEvent({
    required this.clientEventId,
    required this.kind,
    required this.phaseId,
    required this.payload,
    this.sessionId,
    this.segmentId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  final String clientEventId;
  final ClientEventKind kind;
  final String phaseId;
  final String? sessionId;
  final String? segmentId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
}
