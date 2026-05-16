import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';
import '../../core/storage/supabase_upload.dart';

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
      final filenameFromPath = filePath.split(RegExp(r'[\\/]')).last;
      final displayName =
          fileName.trim().isEmpty ? filenameFromPath : fileName.trim();
      final extension = filePath.split('.').last.toLowerCase();
      final mimeType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'pdf' => 'application/pdf',
        'tiff' || 'tif' => 'image/tiff',
        _ => 'application/octet-stream',
      };
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final ext = filePath.contains('.') ? '.${filePath.split('.').last}' : '';
      final storagePath = '$projectId/$timestamp$ext';

      await SupabaseUpload.uploadFile(
        bucket: 'documents',
        storagePath: storagePath,
        file: File(filePath),
        contentType: mimeType,
      );

      final api = ref.read(apiClientProvider);
      await api.dio.post(
        ApiEndpoints.projectDocumentsRegister(projectId),
        data: {
          'storagePath': storagePath,
          'mimeType': mimeType,
          'size': await File(filePath).length(),
          'type': type.apiValue,
          'fileName': displayName,
        },
      );
      ref.invalidate(projectDocumentsProvider(projectId));
    });
  }
}

final projectDocumentsUploadProvider =
    AsyncNotifierProvider<ProjectDocumentsUploadNotifier, void>(
      ProjectDocumentsUploadNotifier.new,
    );
