import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class ProjectGalleryLink {
  const ProjectGalleryLink({
    required this.id,
    required this.token,
    required this.url,
    required this.views,
    required this.createdAt,
    this.expiresAt,
    required this.status,
  });

  final String id;
  final String token;
  final String url;
  final int views;
  final String createdAt;
  final String? expiresAt;
  final String status;

  /// Backend já marca `expired` quando passa a data.
  bool get isActiveNow => status == 'active';

  factory ProjectGalleryLink.fromJson(Map<String, dynamic> json) =>
      ProjectGalleryLink(
        id: json['id'] as String,
        token: json['token'] as String? ?? '',
        url: json['url'] as String? ?? '',
        views: (json['views'] as num?)?.toInt() ?? 0,
        createdAt: json['createdAt'] as String? ?? '',
        expiresAt: json['expiresAt'] as String?,
        status: json['status'] as String? ?? 'active',
      );
}

final projectGalleryLinksProvider =
    FutureProvider.autoDispose.family<List<ProjectGalleryLink>, String>(
  (ref, projectId) async {
    final api = ref.watch(apiClientProvider);
    final res = await api.dio.get<dynamic>(ApiEndpoints.projectGalleryLinks(projectId));
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map<String, dynamic> ? raw['data'] : null) as List<dynamic>? ??
            const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ProjectGalleryLink.fromJson)
        .toList();
  },
);

Future<ProjectGalleryLink> createProjectGalleryLink(
    WidgetRef ref, String projectId) async {
  final api = ref.read(apiClientProvider);
  final res = await api.dio.post<Map<String, dynamic>>(
    ApiEndpoints.projectGalleryLinks(projectId),
    data: const <String, dynamic>{},
  );
  ref.invalidate(projectGalleryLinksProvider(projectId));
  return ProjectGalleryLink.fromJson(res.data!);
}

Future<void> revokeProjectGalleryLink(
    WidgetRef ref, String projectId, String linkId) async {
  final api = ref.read(apiClientProvider);
  await api.dio.delete(ApiEndpoints.galleryLinkById(linkId));
  ref.invalidate(projectGalleryLinksProvider(projectId));
}
