import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../projects/projects_provider.dart';

class AssignmentModel {
  const AssignmentModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    this.workerAvatarUrl,
    required this.workerRating,
    required this.role,
    required this.assignedAt,
  });

  final String id;
  final String workerId;
  final String workerName;
  final String? workerAvatarUrl;
  final double workerRating;
  final String role;
  final DateTime assignedAt;

  factory AssignmentModel.fromJson(Map<String, dynamic> json) {
    final worker = json['worker'] as Map<String, dynamic>?;
    final user = worker?['user'] as Map<String, dynamic>?;
    final assignedRaw = json['assignedAt'];
    DateTime assignedAt;
    if (assignedRaw is String) {
      assignedAt = DateTime.tryParse(assignedRaw) ?? DateTime.now();
    } else {
      assignedAt = DateTime.now();
    }
    return AssignmentModel(
      id: json['id']?.toString() ?? '',
      workerId: json['workerId']?.toString() ?? '',
      workerName: user?['name']?.toString() ??
          worker?['name']?.toString() ??
          'Sem nome',
      workerAvatarUrl: user?['avatarUrl']?.toString(),
      workerRating: double.tryParse('${worker?['rating'] ?? 0}') ?? 0,
      role: json['role']?.toString() ?? 'field_worker',
      assignedAt: assignedAt,
    );
  }
}

class MatchingCandidate {
  const MatchingCandidate({
    required this.workerId,
    required this.name,
    required this.rating,
    required this.available,
  });

  final String workerId;
  final String name;
  final double rating;
  final bool available;

  factory MatchingCandidate.fromJson(Map<String, dynamic> json) => MatchingCandidate(
        workerId: json['workerId']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? json['user']?['name']?.toString() ?? 'Sem nome',
        rating: double.tryParse('${json['rating'] ?? 0}') ?? 0,
        available: json['available'] as bool? ?? false,
      );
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

final matchingCandidatesProvider =
    FutureProvider.family<List<MatchingCandidate>, String>((ref, projectId) async {
  final res =
      await ref.read(apiClientProvider).dio.get('/matching/$projectId/candidates');
  return _extractList(res.data)
      .whereType<Map<String, dynamic>>()
      .map(MatchingCandidate.fromJson)
      .toList();
});

Future<void> assignWorkerToProject(
  WidgetRef ref, {
  required String projectId,
  required String workerId,
}) async {
  await ref.read(apiClientProvider).dio.post(
        '/matching/$projectId/assign',
        data: {'workerId': workerId},
      );
  ref.invalidate(matchingCandidatesProvider(projectId));
  ref.invalidate(adminProjectsProvider(const ProjectFilters()));
  ref.invalidate(adminProjectDetailProvider(projectId));
  ref.invalidate(projectsWithoutWorkersCountProvider);
}
