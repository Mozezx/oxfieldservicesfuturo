import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';
import 'job_timeline_models.dart';

class JobTimelineState {
  const JobTimelineState({
    required this.events,
    this.nextCursor,
    this.loadingMore = false,
    required this.activeTypes,
  });

  final List<TimelineEvent> events;
  final String? nextCursor;
  final bool loadingMore;
  /// Tipos selecionados no filtro; vazio = todos os tipos (sem query `types`).
  final Set<String> activeTypes;

  JobTimelineState copyWith({
    List<TimelineEvent>? events,
    String? nextCursor,
    bool? loadingMore,
    Set<String>? activeTypes,
  }) {
    return JobTimelineState(
      events: events ?? this.events,
      nextCursor: nextCursor ?? this.nextCursor,
      loadingMore: loadingMore ?? this.loadingMore,
      activeTypes: activeTypes ?? this.activeTypes,
    );
  }
}

final jobTimelineProvider = AsyncNotifierProvider.autoDispose
    .family<JobTimelineNotifier, JobTimelineState, String>(
        JobTimelineNotifier.new);

class JobTimelineNotifier
    extends AutoDisposeFamilyAsyncNotifier<JobTimelineState, String> {
  static const int _pageSize = 15;

  late String _projectId;
  Set<String> _typesFilter = {};

  Future<JobTimelineState> _fetch({
    String? cursor,
    List<TimelineEvent>? append,
  }) async {
    final api = ref.read(apiClientProvider);
    final isFirstPage = cursor == null && append == null;
    final noFilter = _typesFilter.isEmpty;
    if (isFirstPage && noFilter) {
      final result = await cachedRemote<JobTimelineState>(
        localDb: ref.read(localDbProvider),
        cacheKey: 'worker:jobs:timeline:$_projectId',
        freshness: const Duration(minutes: 2),
        fetch: () async => _fetchRemote(api: api, cursor: cursor, append: append),
        decode: (json) => JobTimelineState(
          events: (json['events'] as List<dynamic>)
              .map((e) => TimelineEvent.fromJson(e as Map<String, dynamic>))
              .toList(),
          nextCursor: json['nextCursor'] as String?,
          loadingMore: false,
          activeTypes: const {},
        ),
        encode: (state) => {
          'events': state.events
              .map(
                (e) => {
                  'id': e.id,
                  'type': e.type,
                  'timestamp': e.timestamp.toIso8601String(),
                  'actor': {
                    'id': e.actor.id,
                    'name': e.actor.name,
                    'avatarUrl': e.actor.avatarUrl,
                    'role': e.actor.role,
                  },
                  'phase': {
                    'id': e.phase.id,
                    'name': e.phase.name,
                    'order': e.phase.order,
                  },
                  'comment': e.comment,
                  'evidence': e.evidence == null
                      ? null
                      : {
                          'id': e.evidence!.id,
                          'fileUrl': e.evidence!.fileUrl,
                          'annotationData': e.evidence!.annotationData,
                          'latitude': e.evidence!.latitude,
                          'longitude': e.evidence!.longitude,
                        },
                  'metadata': e.metadata,
                },
              )
              .toList(),
          'nextCursor': state.nextCursor,
        },
      );
      return result.data;
    }
    return _fetchRemote(api: api, cursor: cursor, append: append);
  }

  Future<JobTimelineState> _fetchRemote({
    required dynamic api,
    String? cursor,
    List<TimelineEvent>? append,
  }) async {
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

    final events = append != null ? [...append, ...page] : page;

    return JobTimelineState(
      events: events,
      nextCursor: next,
      loadingMore: false,
      activeTypes: Set<String>.from(_typesFilter),
    );
  }

  @override
  Future<JobTimelineState> build(String projectId) async {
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

  /// Substitui o filtro e recarrega do início (query `types` na API).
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
