import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AdminProjectPhase {
  const AdminProjectPhase({required this.status});

  final String status;

  factory AdminProjectPhase.fromJson(Map<String, dynamic> json) =>
      AdminProjectPhase(
        status: json['status']?.toString() ?? 'pending',
      );
}

class AdminProject {
  const AdminProject({
    required this.id,
    required this.title,
    required this.status,
    required this.budget,
    this.location,
    this.phases = const [],
  });

  final String id;
  final String title;
  final String status;
  final double budget;
  final String? location;
  final List<AdminProjectPhase> phases;

  factory AdminProject.fromJson(Map<String, dynamic> json) => AdminProject(
        id: json['id'] as String,
        title: json['title']?.toString() ?? 'Sem titulo',
        status: json['status']?.toString() ?? 'unknown',
        budget: double.tryParse('${json['budget'] ?? 0}') ?? 0,
        location: json['location']?.toString(),
        phases: (json['phases'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(AdminProjectPhase.fromJson)
                .toList() ??
            const [],
      );
}

class ProjectFilters {
  const ProjectFilters({
    this.status,
    this.search = '',
    this.noAssignments,
    this.activeOnly,
  });
  final String? status;
  final String search;
  final bool? noAssignments;
  final bool? activeOnly;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectFilters &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          search == other.search &&
          noAssignments == other.noAssignments &&
          activeOnly == other.activeOnly;

  @override
  int get hashCode =>
      Object.hash(status, search, noAssignments, activeOnly);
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

final adminProjectsProvider =
    FutureProvider.family<List<AdminProject>, ProjectFilters>((ref, filters) async {
  final res = await ref.read(apiClientProvider).dio.get(
        ApiEndpoints.projects,
        queryParameters: {
          if (filters.status != null && filters.status!.isNotEmpty)
            'status': filters.status,
          if (filters.noAssignments == true) 'noAssignments': true,
          if (filters.activeOnly == true) 'active': true,
        },
      );
  final all = _extractList(res.data)
      .whereType<Map<String, dynamic>>()
      .map(AdminProject.fromJson)
      .toList();
  final q = filters.search.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all
      .where((p) =>
          p.title.toLowerCase().contains(q) ||
          p.id.toLowerCase().contains(q) ||
          (p.location?.toLowerCase().contains(q) ?? false))
      .toList();
});

final adminProjectDetailProvider =
    FutureProvider.family<AdminProject, String>((ref, id) async {
  final res = await ref.read(apiClientProvider).dio.get(ApiEndpoints.projectById(id));
  return AdminProject.fromJson(res.data as Map<String, dynamic>);
});

/// Projetos “ativos” sem nenhuma atribuição (corresponde ao cartão do dashboard).
final projectsWithoutWorkersCountProvider = FutureProvider<int>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get(
        ApiEndpoints.projects,
        queryParameters: const {
          'noAssignments': true,
          'active': true,
          'take': 1,
          'skip': 0,
        },
      );
  final data = res.data;
  if (data is Map<String, dynamic>) {
    final total = data['total'];
    if (total is int) return total;
    if (total is num) return total.toInt();
  }
  return _extractList(data).length;
});
