import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http_parser/http_parser.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';

enum ProjectDocumentType {
  contract('CONTRACT', 'Contrato'),
  inspection('INSPECTION', 'Laudo'),
  workOrder('WORK_ORDER', 'Ordem de servico'),
  other('OTHER', 'Outro');

  const ProjectDocumentType(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class ProjectDocumentModel {
  const ProjectDocumentModel({
    required this.id,
    required this.fileUrl,
    required this.fileName,
    required this.type,
    required this.uploadedAt,
  });

  final String id;
  final String fileUrl;
  final String fileName;
  final String type;
  final DateTime? uploadedAt;

  factory ProjectDocumentModel.fromJson(Map<String, dynamic> json) =>
      ProjectDocumentModel(
        id: json['id'] as String,
        fileUrl: json['fileUrl'] as String? ?? '',
        fileName: json['fileName'] as String? ?? '',
        type: json['type'] as String? ?? 'OTHER',
        uploadedAt: json['uploadedAt'] == null
            ? null
            : DateTime.tryParse(json['uploadedAt'].toString()),
      );
}

final projectDocumentsProvider = FutureProvider.family
    .autoDispose<List<ProjectDocumentModel>, String>((ref, projectId) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<ProjectDocumentModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:jobs:documents:$projectId',
    freshness: const Duration(minutes: 5),
    fetch: () async {
      final res = await api.dio.get(ApiEndpoints.projectDocuments(projectId));
      final raw = res.data as List<dynamic>? ?? [];
      return raw
          .map((e) => ProjectDocumentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => ProjectDocumentModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (list) => list
        .map(
          (d) => {
            'id': d.id,
            'fileUrl': d.fileUrl,
            'fileName': d.fileName,
            'type': d.type,
            'uploadedAt': d.uploadedAt?.toIso8601String(),
          },
        )
        .toList(),
  );
  return result.data;
});

final projectDocumentUploadProgressProvider =
    StateProvider.autoDispose.family<double?, String>((ref, projectId) => null);

class ProjectDocumentsUploadNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> upload({
    required String projectId,
    required String filePath,
    required String fileName,
    required ProjectDocumentType type,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);
      final extension = filePath.split('.').last.toLowerCase();
      final mediaType = switch (extension) {
        'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
        'png' => MediaType('image', 'png'),
        'pdf' => MediaType('application', 'pdf'),
        _ => MediaType('application', 'octet-stream'),
      };
      final filenameFromPath = filePath.split(RegExp(r'[\\/]')).last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: filenameFromPath,
          contentType: mediaType,
        ),
        'type': type.apiValue,
        'fileName': fileName.trim().isEmpty ? filenameFromPath : fileName.trim(),
      });
      await api.dio.post(
        ApiEndpoints.projectDocuments(projectId),
        data: formData,
        onSendProgress: onSendProgress,
        options: Options(
          sendTimeout: const Duration(minutes: 3),
          receiveTimeout: const Duration(minutes: 3),
        ),
      );
      ref.invalidate(projectDocumentsProvider(projectId));
    });
  }
}

final projectDocumentsUploadProvider =
    AsyncNotifierProvider<ProjectDocumentsUploadNotifier, void>(
      ProjectDocumentsUploadNotifier.new,
    );
