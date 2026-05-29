import 'package:flutter_test/flutter_test.dart';

import 'package:ox_app_worker/features/execution/time/models/geofence_state.dart';
import 'package:ox_app_worker/features/execution/time/notifiers/geofence_state_machine.dart';

void main() {
  late DateTime now;
  GeofenceStateMachine makeSm({
    double enter = 150,
    double exit = 200,
    Duration debounce = const Duration(seconds: 30),
    double maxAccuracy = 100,
  }) {
    return GeofenceStateMachine(
      enterRadiusM: enter,
      exitRadiusM: exit,
      debounce: debounce,
      maxAccuracyM: maxAccuracy,
      clock: () => now,
    );
  }

  setUp(() {
    now = DateTime.utc(2026, 5, 23, 10);
  });

  GeofenceTransition? feed(
    GeofenceStateMachine sm, {
    required double distance,
    double? accuracy,
    double latitude = 41.0,
    double longitude = -8.0,
  }) {
    return sm.feed(
      latitude: latitude,
      longitude: longitude,
      distanceToAnchorM: distance,
      accuracyM: accuracy,
      occurredAt: now,
    );
  }

  test('first stable inside reading emits an ENTER transition', () {
    // unknown → insideStable does emit ENTER. The notifier guards against
    // double-opening when a MANUAL_START segment is already running.
    final sm = makeSm();
    final t = feed(sm, distance: 50);
    expect(t, isNotNull);
    expect(t!.isEnter, isTrue);
    expect(sm.currentZone, GeofenceZone.insideStable);
  });

  test('exit transition fires when distance crosses exitRadius from inside', () {
    final sm = makeSm();
    feed(sm, distance: 50); // settle inside (emits enter)
    now = now.add(const Duration(minutes: 1));
    final t = feed(sm, distance: 250);
    expect(t, isNotNull);
    expect(t!.isExit, isTrue);
    expect(sm.currentZone, GeofenceZone.outsideStable);
  });

  test('enter transition fires when worker returns inside enterRadius', () {
    final sm = makeSm();
    feed(sm, distance: 50);
    now = now.add(const Duration(minutes: 1));
    feed(sm, distance: 250); // exit
    now = now.add(const Duration(minutes: 5));
    final t = feed(sm, distance: 100);
    expect(t, isNotNull);
    expect(t!.isEnter, isTrue);
    expect(sm.currentZone, GeofenceZone.insideStable);
  });

  test('dead-zone between enter and exit radii keeps the last stable zone', () {
    final sm = makeSm();
    feed(sm, distance: 50); // inside
    now = now.add(const Duration(minutes: 1));
    expect(feed(sm, distance: 175), isNull); // in dead-zone, still inside
    expect(sm.currentZone, GeofenceZone.insideStable);

    now = now.add(const Duration(minutes: 1));
    feed(sm, distance: 250); // exit
    expect(sm.currentZone, GeofenceZone.outsideStable);

    now = now.add(const Duration(minutes: 1));
    expect(feed(sm, distance: 175), isNull); // in dead-zone, still outside
    expect(sm.currentZone, GeofenceZone.outsideStable);
  });

  test('debounce suppresses a transition that follows another within the window', () {
    final sm = makeSm(debounce: const Duration(seconds: 30));
    feed(sm, distance: 50); // inside
    now = now.add(const Duration(seconds: 60));
    final exit = feed(sm, distance: 250);
    expect(exit, isNotNull);

    // Bounce back inside immediately — should be debounced
    now = now.add(const Duration(seconds: 5));
    final bounced = feed(sm, distance: 50);
    expect(bounced, isNull);
    // Zone unchanged from the suppressed transition
    expect(sm.currentZone, GeofenceZone.outsideStable);

    // After debounce window passes, transition is allowed
    now = now.add(const Duration(seconds: 35));
    final later = feed(sm, distance: 50);
    expect(later, isNotNull);
    expect(later!.isEnter, isTrue);
    expect(sm.currentZone, GeofenceZone.insideStable);
  });

  test('low-accuracy samples are ignored for transitions', () {
    final sm = makeSm(maxAccuracy: 100);
    feed(sm, distance: 50); // settle inside

    now = now.add(const Duration(minutes: 1));
    // 250m away but GPS is unreliable → no transition
    final t = feed(sm, distance: 250, accuracy: 200);
    expect(t, isNull);
    expect(sm.currentZone, GeofenceZone.insideStable);

    // A trustworthy reading at the same distance flips the zone
    final t2 = feed(sm, distance: 250, accuracy: 15);
    expect(t2, isNotNull);
    expect(t2!.isExit, isTrue);
  });

  test('reset reverts the SM to unknown and re-enables fresh transitions', () {
    final sm = makeSm();
    feed(sm, distance: 50);
    now = now.add(const Duration(minutes: 1));
    feed(sm, distance: 250);
    expect(sm.currentZone, GeofenceZone.outsideStable);

    sm.reset();
    expect(sm.currentZone, GeofenceZone.unknown);

    // First sample after reset is treated as fresh; debounce window cleared.
    final t = feed(sm, distance: 50);
    expect(t, isNotNull);
    expect(t!.isEnter, isTrue);
    expect(sm.currentZone, GeofenceZone.insideStable);
  });

  test('starting outside the geofence does not emit an EXIT', () {
    // Worker pressed "Iniciar" off-site (M6 edge case: grace period). The SM
    // simply marks them as outsideStable; the notifier is responsible for
    // closing the MANUAL_START segment after the grace period.
    final sm = makeSm();
    final t = feed(sm, distance: 500);
    expect(t, isNull);
    expect(sm.currentZone, GeofenceZone.outsideStable);
  });

  test('asserts enter radius is strictly less than exit radius', () {
    expect(
      () => GeofenceStateMachine(enterRadiusM: 200, exitRadiusM: 200),
      throwsA(isA<AssertionError>()),
    );
  });
}
