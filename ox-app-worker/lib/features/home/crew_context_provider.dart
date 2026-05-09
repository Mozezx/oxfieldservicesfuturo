import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class CrewContextMember {
  const CrewContextMember({
    required this.workerId,
    required this.name,
    this.avatarUrl,
    required this.isMe,
  });

  final String workerId;
  final String name;
  final String? avatarUrl;
  final bool isMe;

  factory CrewContextMember.fromJson(Map<String, dynamic> json) =>
      CrewContextMember(
        workerId: json['workerId'] as String,
        name: json['name'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String?,
        isMe: json['isMe'] as bool? ?? false,
      );
}

class CrewContextProject {
  const CrewContextProject({
    required this.id,
    required this.title,
    required this.status,
    required this.location,
  });

  final String id;
  final String title;
  final String status;
  final String location;

  factory CrewContextProject.fromJson(Map<String, dynamic> json) =>
      CrewContextProject(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        status: json['status'] as String? ?? '',
        location: json['location'] as String? ?? '',
      );
}

class CrewContextCrew {
  const CrewContextCrew({
    required this.id,
    required this.name,
    this.description,
    required this.members,
    required this.projects,
  });

  final String id;
  final String name;
  final String? description;
  final List<CrewContextMember> members;
  final List<CrewContextProject> projects;

  factory CrewContextCrew.fromJson(Map<String, dynamic> json) => CrewContextCrew(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        description: json['description'] as String?,
        members: (json['members'] as List<dynamic>? ?? [])
            .map((e) => CrewContextMember.fromJson(e as Map<String, dynamic>))
            .toList(),
        projects: (json['projects'] as List<dynamic>? ?? [])
            .map((e) => CrewContextProject.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Colegas no mesmo projeto (assignments + lead do contrato), mesmo fora da crew.
class ProjectTeamContext {
  const ProjectTeamContext({
    required this.project,
    required this.members,
  });

  final CrewContextProject project;
  final List<CrewContextMember> members;

  factory ProjectTeamContext.fromJson(Map<String, dynamic> json) =>
      ProjectTeamContext(
        project: CrewContextProject.fromJson(
          json['project'] as Map<String, dynamic>,
        ),
        members: (json['members'] as List<dynamic>? ?? [])
            .map((e) => CrewContextMember.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CrewContextPayload {
  const CrewContextPayload({
    required this.crews,
    required this.projectTeams,
  });

  final List<CrewContextCrew> crews;
  final List<ProjectTeamContext> projectTeams;

  factory CrewContextPayload.fromJson(Map<String, dynamic> json) =>
      CrewContextPayload(
        crews: (json['crews'] as List<dynamic>? ?? [])
            .map((e) => CrewContextCrew.fromJson(e as Map<String, dynamic>))
            .toList(),
        projectTeams: (json['projectTeams'] as List<dynamic>? ?? [])
            .map((e) => ProjectTeamContext.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

final crewContextProvider = FutureProvider<CrewContextPayload>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.workerMyCrewContext);
  final body = res.data as Map<String, dynamic>;
  return CrewContextPayload.fromJson(body);
});
