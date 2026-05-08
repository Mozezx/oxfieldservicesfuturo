import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _isOnline(dynamic event) {
  if (event is ConnectivityResult) {
    return event != ConnectivityResult.none;
  }
  if (event is List<ConnectivityResult>) {
    if (event.isEmpty) return false;
    return event.any((e) => e != ConnectivityResult.none);
  }
  return false;
}

/// Live connectivity flag for the worker app.
///
/// Streams `true` when at least one transport is up. Used by:
/// - `OxOfflineBanner` to show the offline strip
/// - `OutboxService` to drain queued actions on reconnect
/// - Read-side cache helpers to skip remote calls when no point trying.
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final initial = await Connectivity().checkConnectivity();
  yield _isOnline(initial);
  yield* Connectivity().onConnectivityChanged.map(_isOnline).distinct();
});

/// Synchronous best-effort getter — returns `true` if no value has streamed yet
/// (we assume online by default; the first stream tick corrects within ms).
bool isOnlineNow(WidgetRef ref) {
  final async = ref.read(connectivityProvider);
  return async.maybeWhen(data: (v) => v, orElse: () => true);
}
