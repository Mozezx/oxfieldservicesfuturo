import 'package:flutter_test/flutter_test.dart';

import 'package:ox_app_worker/features/execution/time/models/client_event.dart';

void main() {
  // The backend validates clientEventId with `@IsUUID()`, so any drift in
  // [generateClientUuid] would silently reject every timer event the worker
  // sends. Lock the format here.
  final uuidV4 = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  test('generateClientUuid returns RFC 4122 v4 strings', () {
    for (var i = 0; i < 200; i++) {
      final id = generateClientUuid();
      expect(uuidV4.hasMatch(id), isTrue, reason: 'malformed: $id');
    }
  });

  test('generateClientUuid is collision-free across 10k calls', () {
    final seen = <String>{};
    for (var i = 0; i < 10000; i++) {
      expect(seen.add(generateClientUuid()), isTrue);
    }
  });
}
