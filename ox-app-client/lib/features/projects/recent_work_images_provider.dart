import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class RecentWorkImageItem {
  const RecentWorkImageItem({
    required this.id,
    required this.url,
    required this.type,
    required this.uploadedAt,
    this.capturedAt,
    this.uploaderName,
    required this.projectId,
    required this.source,
    this.phaseId,
  });

  final String id;
  final String url;
  final String type;
  final DateTime uploadedAt;
  final DateTime? capturedAt;
  final String? uploaderName;
  final String projectId;
  final String source;
  final String? phaseId;

  factory RecentWorkImageItem.fromJson(Map<String, dynamic> json) {
    return RecentWorkImageItem(
      id: json['id'] as String,
      url: ApiEndpoints.resolvePublicMediaUrl(json['url'] as String),
      type: json['type'] as String? ?? 'image/jpeg',
      uploadedAt: DateTime.parse(json['uploadedAt'].toString()),
      capturedAt: json['capturedAt'] == null
          ? null
          : DateTime.tryParse(json['capturedAt'].toString()),
      uploaderName: json['uploaderName'] as String?,
      projectId: json['projectId'] as String,
      source: json['source'] as String? ?? 'direct',
      phaseId: json['phaseId'] as String?,
    );
  }
}

final recentWorkImagesProvider =
    FutureProvider.autoDispose<List<RecentWorkImageItem>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(
    ApiEndpoints.projectsRecentWorkImages,
    queryParameters: const {'limit': 40},
  );
  final raw = res.data as List<dynamic>? ?? [];
  return raw
      .map((e) => RecentWorkImageItem.fromJson(e as Map<String, dynamic>))
      .toList();
});
