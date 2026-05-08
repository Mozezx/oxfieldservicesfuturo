import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../assignments/assignments_provider.dart';
import '../matching/matching_provider.dart';
import '../projects/projects_provider.dart';

class CrewMemberModel {
  const CrewMemberModel({
    required this.workerId,
    required this.workerName,
    this.avatarUrl,
    required this.addedAt,
  });

  final String workerId;
  final String workerName;
  final String? avatarUrl;
  final DateTime addedAt;

  factory CrewMemberModel.fromJson(Map<String, dynamic> json) {
    final worker = json['worker'] as Map<String, dynamic>?;
    final user = worker?['user'] as Map<String, dynamic>?;
    final name =
        user?['name']?.toString() ?? worker?['name']?.toString() ?? '—';
    final avatar = user?['avatarUrl']?.toString();
    final wid =
        json['workerId']?.toString() ?? worker?['id']?.toString() ?? '';
    final added = DateTime.tryParse(json['addedAt']?.toString() ?? '');
    return CrewMemberModel(
      workerId: wid,
      workerName: name,
      avatarUrl: avatar != null && avatar.isEmpty ? null : avatar,
      addedAt: added ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class CrewModel {
  const CrewModel({
    required this.id,
    required this.name,
    this.description,
    required this.members,
    required this.memberCount,
  });

  final String id;
  final String name;
  final String? description;
  final List<CrewMemberModel> members;
  final int memberCount;

  factory CrewModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    final members = rawMembers
        .whereType<Map<String, dynamic>>()
        .map(CrewMemberModel.fromJson)
        .toList();
    return CrewModel(
      id: json['id'] as String,
      name: json['name']?.toString() ?? '—',
      description: json['description']?.toString(),
      members: members,
      memberCount: members.length,
    );
  }

  String memberPreviewNames({int maxNames = 4}) {
    if (members.isEmpty) return '';
    final names = members.take(maxNames).map((m) => m.workerName).join(' · ');
    if (members.length > maxNames) {
      return '$names · +${members.length - maxNames}';
    }
    return names;
  }
}

class AssignCrewResultModel {
  const AssignCrewResultModel({
    required this.assigned,
    required this.skippedDuplicate,
    required this.skippedUnavailable,
  });

  final List<String> assigned;
  final List<String> skippedDuplicate;
  final List<String> skippedUnavailable;

  factory AssignCrewResultModel.fromJson(Map<String, dynamic> json) {
    List<String> ids(String key) {
      final v = json[key];
      if (v is List) {
        return v.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return AssignCrewResultModel(
      assigned: ids('assigned'),
      skippedDuplicate: ids('skippedDuplicate'),
      skippedUnavailable: ids('skippedUnavailable'),
    );
  }
}

List<dynamic> _extractList(dynamic body) {
  if (body is List) return body;
  if (body is Map<String, dynamic>) {
    final data = body['data'];
    if (data is List) return data;
  }
  return const [];
}

final crewsProvider = FutureProvider<List<CrewModel>>((ref) async {
  final res =
      await ref.read(apiClientProvider).dio.get(ApiEndpoints.crews);
  return _extractList(res.data)
      .whereType<Map<String, dynamic>>()
      .map(CrewModel.fromJson)
      .toList();
});

Future<void> createCrew(
  WidgetRef ref, {
  required String name,
  String? description,
}) async {
  await ref.read(apiClientProvider).dio.post(
        ApiEndpoints.crews,
        data: {
          'name': name.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
        },
      );
  ref.invalidate(crewsProvider);
}

Future<void> deleteCrew(WidgetRef ref, {required String crewId}) async {
  await ref.read(apiClientProvider).dio.delete(ApiEndpoints.crewDetail(crewId));
  ref.invalidate(crewsProvider);
}

Future<void> addCrewMember(
  WidgetRef ref, {
  required String crewId,
  required String workerId,
}) async {
  await ref.read(apiClientProvider).dio.post(
        ApiEndpoints.crewMembers(crewId),
        data: {'workerId': workerId},
      );
  ref.invalidate(crewsProvider);
}

Future<void> removeCrewMember(
  WidgetRef ref, {
  required String crewId,
  required String workerId,
}) async {
  await ref.read(apiClientProvider).dio.delete(
        ApiEndpoints.crewMemberRemove(crewId, workerId),
      );
  ref.invalidate(crewsProvider);
}

Future<AssignCrewResultModel> assignCrewToProject(
  WidgetRef ref, {
  required String projectId,
  required String crewId,
  required String role,
}) async {
  final res = await ref.read(apiClientProvider).dio.post(
        ApiEndpoints.assignCrewToProject(projectId),
        data: {'crewId': crewId, 'role': role},
      );
  final body = res.data;
  final map = body is Map<String, dynamic>
      ? body
      : <String, dynamic>{};
  final result = AssignCrewResultModel.fromJson(map);
  ref.invalidate(projectAssignmentsProvider(projectId));
  ref.invalidate(matchingCandidatesProvider(projectId));
  ref.invalidate(adminProjectsProvider(const ProjectFilters()));
  ref.invalidate(adminProjectDetailProvider(projectId));
  ref.invalidate(projectsWithoutWorkersCountProvider);
  return result;
}
