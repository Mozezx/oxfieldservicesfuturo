import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';
import '../../core/sync/evidence_sync.dart';

class ToolCategoryModel {
  const ToolCategoryModel({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  factory ToolCategoryModel.fromJson(Map<String, dynamic> json) =>
      ToolCategoryModel(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
      );
}

class ToolCheckoutBriefModel {
  const ToolCheckoutBriefModel({
    required this.id,
    required this.workerId,
    required this.status,
    required this.holderName,
  });

  final String id;
  final String workerId;
  final String status;
  final String holderName;

  factory ToolCheckoutBriefModel.fromJson(Map<String, dynamic> json) {
    final user = json['worker']?['user'] as Map<String, dynamic>?;
    return ToolCheckoutBriefModel(
      id: json['id'] as String,
      workerId: json['workerId'] as String,
      status: json['status'] as String? ?? 'CHECKED_OUT',
      holderName: user?['name'] as String? ?? '',
    );
  }
}

class ToolModel {
  const ToolModel({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.category,
    this.imageUrl,
    this.checkouts = const [],
  });

  final String id;
  final String name;
  final String? imageUrl;
  final String categoryId;
  final ToolCategoryModel category;
  final List<ToolCheckoutBriefModel> checkouts;

  ToolCheckoutBriefModel? get activeCheckout =>
      checkouts.isNotEmpty ? checkouts.first : null;

  factory ToolModel.fromJson(Map<String, dynamic> json) => ToolModel(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        categoryId: json['categoryId'] as String,
        category: ToolCategoryModel.fromJson(
          json['category'] as Map<String, dynamic>,
        ),
        checkouts: (json['checkouts'] as List<dynamic>? ?? [])
            .map(
              (e) => ToolCheckoutBriefModel.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
      );
}

/// Matches ox-backend `ToolCheckoutStatus` values relevant to UI.
const String kToolCheckoutCheckedOut = 'CHECKED_OUT';
const String kToolCheckoutReturnPending = 'RETURN_PENDING';

enum ToolInventoryBadgeKind {
  available,
  withMe,
  awaitingAdminMine,
  inUseOther,
  awaitingAdminOther,
}

ToolInventoryBadgeKind toolInventoryBadgeKind(
  ToolModel tool,
  String? myWorkerId,
) {
  final co = tool.activeCheckout;
  if (co == null) return ToolInventoryBadgeKind.available;
  final mine = myWorkerId != null && co.workerId == myWorkerId;
  final pending = co.status == kToolCheckoutReturnPending;
  if (mine) {
    return pending
        ? ToolInventoryBadgeKind.awaitingAdminMine
        : ToolInventoryBadgeKind.withMe;
  }
  return pending
      ? ToolInventoryBadgeKind.awaitingAdminOther
      : ToolInventoryBadgeKind.inUseOther;
}

final toolCategoriesProvider =
    FutureProvider.autoDispose<List<ToolCategoryModel>>((ref) async {
  final api = ref.read(apiClientProvider);
  final result = await cachedRemote<List<ToolCategoryModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:tools:categories',
    freshness: const Duration(minutes: 30),
    fetch: () async {
      final res = await api.dio.get<List<dynamic>>(ApiEndpoints.toolCategories);
      return (res.data ?? [])
          .map((e) => ToolCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => ToolCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (items) =>
        items.map((e) => {'id': e.id, 'name': e.name}).toList(),
  );
  return result.data;
});

final toolsListProvider = FutureProvider.autoDispose
    .family<List<ToolModel>, String?>((ref, categoryId) async {
  final api = ref.read(apiClientProvider);
  final key = (categoryId == null || categoryId.isEmpty)
      ? 'worker:tools:list:all'
      : 'worker:tools:list:$categoryId';
  final result = await cachedRemote<List<ToolModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: key,
    freshness: const Duration(minutes: 2),
    fetch: () async {
      final res = await api.dio.get<List<dynamic>>(
        ApiEndpoints.tools,
        queryParameters: categoryId == null || categoryId.isEmpty
            ? null
            : {'categoryId': categoryId},
      );
      return (res.data ?? [])
          .map((e) => ToolModel.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => ToolModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (items) => items
        .map(
          (e) => {
            'id': e.id,
            'name': e.name,
            'imageUrl': e.imageUrl,
            'categoryId': e.categoryId,
            'category': {'id': e.category.id, 'name': e.category.name},
            'checkouts': e.checkouts
                .map(
                  (c) => {
                    'id': c.id,
                    'workerId': c.workerId,
                    'status': c.status,
                    'worker': {
                      'user': {'name': c.holderName},
                    },
                  },
                )
                .toList(),
          },
        )
        .toList(),
  );
  return result.data;
});

final toolDetailProvider =
    FutureProvider.autoDispose.family<ToolModel, String>((ref, toolId) async {
  final api = ref.read(apiClientProvider);
  final result = await cachedRemote<ToolModel>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:tools:detail:$toolId',
    freshness: const Duration(minutes: 2),
    fetch: () async {
      final res =
          await api.dio.get<Map<String, dynamic>>(ApiEndpoints.toolById(toolId));
      return ToolModel.fromJson(res.data ?? {});
    },
    decode: (json) => ToolModel.fromJson(json as Map<String, dynamic>),
    encode: (e) => {
      'id': e.id,
      'name': e.name,
      'imageUrl': e.imageUrl,
      'categoryId': e.categoryId,
      'category': {'id': e.category.id, 'name': e.category.name},
      'checkouts': e.checkouts
          .map(
            (c) => {
              'id': c.id,
              'workerId': c.workerId,
              'status': c.status,
              'worker': {
                'user': {'name': c.holderName},
              },
            },
          )
          .toList(),
    },
  );
  return result.data;
});

Future<void> requestToolCheckout(WidgetRef ref, String toolId) async {
  final repo = ref.read(evidenceLocalRepositoryProvider);
  await repo.enqueueAction(
    idPrefix: toolId,
    actionType: EvidenceOutboxActionType.toolCheckout,
    entityId: toolId,
  );
  ref.read(evidenceSyncServiceProvider).flushQueue();
  ref.invalidate(toolsListProvider);
  ref.invalidate(toolDetailProvider(toolId));
}

Future<void> returnToolCheckout(WidgetRef ref, String toolId) async {
  final repo = ref.read(evidenceLocalRepositoryProvider);
  await repo.enqueueAction(
    idPrefix: toolId,
    actionType: EvidenceOutboxActionType.toolReturn,
    entityId: toolId,
  );
  ref.read(evidenceSyncServiceProvider).flushQueue();
  ref.invalidate(toolsListProvider);
  ref.invalidate(toolDetailProvider(toolId));
}
