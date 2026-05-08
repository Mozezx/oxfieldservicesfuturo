import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import 'public_project_models.dart';

final publicProjectRepositoryProvider =
    Provider<PublicProjectRepository>((ref) {
  return PublicProjectRepository(ref.read(apiClientProvider));
});

class PublicProjectRepository {
  PublicProjectRepository(this._api);

  final ApiClient _api;

  Future<PublicProjectViewDto> getPublicProject(String token) async {
    final res = await _api.dio.get<Map<String, dynamic>>(
      ApiEndpoints.publicProject(token),
    );
    return PublicProjectViewDto.fromJson(res.data!);
  }

  Future<PublicPhaseCommentDto> postPhaseComment({
    required String token,
    required String phaseId,
    required String authorName,
    required String body,
  }) async {
    final path =
        '/projects/public/${Uri.encodeComponent(token)}/phases/${Uri.encodeComponent(phaseId)}/comments';
    final res = await _api.dio.post<Map<String, dynamic>>(
      path,
      data: {'authorName': authorName, 'body': body},
    );
    return PublicPhaseCommentDto.fromJson(res.data!);
  }
}
