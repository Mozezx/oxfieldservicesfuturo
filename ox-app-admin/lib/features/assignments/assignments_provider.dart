import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../matching/matching_provider.dart';
import '../projects/projects_provider.dart';

final projectAssignmentsProvider =
    FutureProvider.family<List<AssignmentModel>, String>((ref, projectId) async {
  final res = await ref.read(apiClientProvider).dio.get(
        ApiEndpoints.projectAssignments(projectId),
      );
  final body = res.data;
  final list = body is List
      ? body
      : (body is Map<String, dynamic> ? body['data'] : null);
  if (list is! List) return const [];
  return list
      .whereType<Map<String, dynamic>>()
      .map(AssignmentModel.fromJson)
      .toList();
});

Future<void> assignWorkerToProjectWithRole(
  WidgetRef ref, {
  required String projectId,
  required String workerId,
  required String role,
}) async {
  await ref.read(apiClientProvider).dio.post(
        ApiEndpoints.projectAssignments(projectId),
        data: {'workerId': workerId, 'role': role},
      );
  ref.invalidate(projectAssignmentsProvider(projectId));
  ref.invalidate(matchingCandidatesProvider(projectId));
  ref.invalidate(adminProjectsProvider(const ProjectFilters()));
  ref.invalidate(adminProjectDetailProvider(projectId));
  ref.invalidate(projectsWithoutWorkersCountProvider);
}

Future<void> unassignWorkerFromProject(
  WidgetRef ref, {
  required String projectId,
  required String workerId,
}) async {
  await ref.read(apiClientProvider).dio.delete(
        ApiEndpoints.projectUnassign(projectId, workerId),
      );
  ref.invalidate(projectAssignmentsProvider(projectId));
  ref.invalidate(matchingCandidatesProvider(projectId));
  ref.invalidate(adminProjectsProvider(const ProjectFilters()));
  ref.invalidate(adminProjectDetailProvider(projectId));
  ref.invalidate(projectsWithoutWorkersCountProvider);
}
