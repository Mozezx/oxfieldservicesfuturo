import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import 'project_timeline_models.dart';

class ProjectTimelineState {
  const ProjectTimelineState({
    required this.events,
    this.nextCursor,
    this.loadingMore = false,
    required this.activeTypes,
  });

  final List<TimelineEvent> events;
  final String? nextCursor;
  final bool loadingMore;
  /// Tipos selecionados no filtro; vazio = todos os tipos.
  final Set<String> activeTypes;

  ProjectTimelineState copyWith({
    List<TimelineEvent>? events,
    String? nextCursor,
    bool? loadingMore,
    Set<String>? activeTypes,
  }) {
    return ProjectTimelineState(
      events: events ?? this.events,
      nextCursor: nextCursor ?? this.nextCursor,
      loadingMore: loadingMore ?? this.loadingMore,
      activeTypes: activeTypes ?? this.activeTypes,
    );
  }
}

final projectTimelineProvider = AsyncNotifierProvider.autoDispose
    .family<ProjectTimelineNotifier, ProjectTimelineState, String>(
        ProjectTimelineNotifier.new);

class ProjectTimelineNotifier
    extends AutoDisposeFamilyAsyncNotifier<ProjectTimelineState, String> {
  static const int _pageSize = 20;

  late String _projectId;
  Set<String> _typesFilter = {};

  Future<ProjectTimelineState> _fetch({String? cursor, List<TimelineEvent>? append}) async {
    final api = ref.read(apiClientProvider);
    final q = <String, dynamic>{'limit': _pageSize};
    if (cursor != null && cursor.isNotEmpty) q['cursor'] = cursor;
    if (_typesFilter.isNotEmpty) q['types'] = _typesFilter.join(',');

    final res = await api.dio.get<Map<String, dynamic>>(
      ApiEndpoints.projectTimeline(_projectId),
      queryParameters: q,
    );
    final body = res.data ?? {};
    final raw = body['events'] as List<dynamic>? ?? const [];
    final page = raw
        .map((e) => TimelineEvent.fromJson(e as Map<String, dynamic>))
        .toList();
    final next = body['nextCursor'] as String?;

    final events =
        append != null ? [...append, ...page] : page;

    return ProjectTimelineState(
      events: events,
      nextCursor: next,
      loadingMore: false,
      activeTypes: Set<String>.from(_typesFilter),
    );
  }

  @override
  Future<ProjectTimelineState> build(String projectId) async {
    _projectId = projectId;
    return _fetch();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch());
  }

  Future<void> loadMore() async {
    final cur = state.valueOrNull;
    final cursor = cur?.nextCursor;
    if (cur == null || cur.loadingMore || cursor == null) return;

    state = AsyncData(cur.copyWith(loadingMore: true));
    try {
      final next = await _fetch(cursor: cursor, append: cur.events);
      state = AsyncData(next);
    } catch (_) {
      state = AsyncData(cur.copyWith(loadingMore: false));
    }
  }

  /// Substitui o filtro e recarrega do início.
  Future<void> setTypes(Set<String> types) async {
    final normalized = types.where((t) => t.trim().isNotEmpty).toSet();
    if (normalized.length == _typesFilter.length &&
        normalized.every(_typesFilter.contains)) {
      return;
    }
    _typesFilter = normalized;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch());
  }
}
