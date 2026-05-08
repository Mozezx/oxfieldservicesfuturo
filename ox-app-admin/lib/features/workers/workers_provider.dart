import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AdminWorker {
  const AdminWorker({
    required this.id,
    required this.name,
    required this.available,
    required this.rating,
    this.skills = const [],
    this.accessTier = 'standard',
    this.activeAssignmentsCount = 0,
  });

  final String id;
  final String name;
  final bool available;
  final double rating;
  final List<String> skills;
  /// `standard` | `restricted`
  final String accessTier;
  final int activeAssignmentsCount;

  factory AdminWorker.fromJson(Map<String, dynamic> json) => AdminWorker(
        id: json['id'] as String,
        name: json['user']?['name']?.toString() ?? json['name']?.toString() ?? 'Sem nome',
        available: json['available'] as bool? ?? false,
        rating: double.tryParse('${json['rating'] ?? 0}') ?? 0,
        skills: (json['skills'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        accessTier: json['accessTier']?.toString() ?? 'standard',
        activeAssignmentsCount: _parseAssignmentCount(json),
      );
}

int _parseAssignmentCount(Map<String, dynamic> json) {
  final direct = json['activeAssignmentsCount'];
  if (direct is int) return direct;
  if (direct is num) return direct.toInt();
  final nested = json['_count'];
  if (nested is Map<String, dynamic>) {
    final n = nested['assignments'];
    if (n is int) return n;
    if (n is num) return n.toInt();
  }
  return 0;
}

class WorkerFilters {
  const WorkerFilters({this.available, this.search = ''});
  final bool? available;
  final String search;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkerFilters &&
          runtimeType == other.runtimeType &&
          available == other.available &&
          search == other.search;

  @override
  int get hashCode => Object.hash(available, search);
}

List<dynamic> _extractList(dynamic body) {
  if (body is List) return body;
  if (body is Map<String, dynamic>) {
    final data = body['data'];
    if (data is List) return data;
    final items = body['items'];
    if (items is List) return items;
  }
  return const [];
}

final adminWorkersProvider =
    FutureProvider.family<List<AdminWorker>, WorkerFilters>((ref, filters) async {
  final res = await ref.read(apiClientProvider).dio.get(
        ApiEndpoints.workers,
        queryParameters: {
          if (filters.available != null) 'available': filters.available,
        },
      );
  final all = _extractList(res.data)
      .whereType<Map<String, dynamic>>()
      .map(AdminWorker.fromJson)
      .toList();
  final q = filters.search.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all.where((w) {
    final skillsText = w.skills.join(' ').toLowerCase();
    return w.name.toLowerCase().contains(q) ||
        w.id.toLowerCase().contains(q) ||
        skillsText.contains(q);
  }).toList();
});

final adminWorkerDetailProvider =
    FutureProvider.family<AdminWorker, String>((ref, id) async {
  final res = await ref.read(apiClientProvider).dio.get(ApiEndpoints.workerById(id));
  return AdminWorker.fromJson(res.data as Map<String, dynamic>);
});

Future<void> updateWorkerAccessTier(
  WidgetRef ref, {
  required String workerId,
  required String accessTier,
}) async {
  await ref.read(apiClientProvider).dio.patch(
        ApiEndpoints.workerById(workerId),
        data: {'accessTier': accessTier},
      );
  ref.invalidate(adminWorkerDetailProvider(workerId));
  ref.invalidate(adminWorkersProvider(const WorkerFilters()));
}
