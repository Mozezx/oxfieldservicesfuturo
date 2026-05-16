import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import 'active_phase.dart';

final activePhasesProvider =
    AsyncNotifierProvider<ActivePhasesNotifier, List<ActivePhase>>(
        ActivePhasesNotifier.new);

class ActivePhasesNotifier extends AsyncNotifier<List<ActivePhase>> {
  Timer? _refreshTimer;

  @override
  Future<List<ActivePhase>> build() async {
    ref.onDispose(() => _refreshTimer?.cancel());
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      ref.invalidateSelf();
    });
    return _fetch();
  }

  Future<List<ActivePhase>> _fetch() async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.get(ApiEndpoints.inspectorActivePhases);
    final list = res.data as List<dynamic>;
    return list
        .map((e) => ActivePhase.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}
