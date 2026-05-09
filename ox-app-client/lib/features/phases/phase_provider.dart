import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class EvidenceModel {
  const EvidenceModel({
    required this.id,
    required this.url,
    required this.type,
    this.projectId,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    this.capturedAt,
    this.uploadedAt,
  });
  final String id;
  final String url;
  final String type;
  final String? projectId;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;
  final DateTime? capturedAt;
  /// Servidor (listagem/detalhe); usado para ordenar capa do cartão.
  final DateTime? uploadedAt;

  factory EvidenceModel.fromJson(Map<String, dynamic> json) => EvidenceModel(
        id: json['id'] as String,
        url: ApiEndpoints.resolvePublicMediaUrl(json['url'] as String),
        type: json['type'] as String? ?? 'photo',
        projectId: json['projectId'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        gpsAccuracy: (json['gpsAccuracy'] as num?)?.toDouble(),
        capturedAt: json['capturedAt'] == null
            ? null
            : DateTime.tryParse(json['capturedAt'].toString()),
        uploadedAt: json['uploadedAt'] == null
            ? null
            : DateTime.tryParse(json['uploadedAt'].toString()),
      );

  bool get isVideo => type.toLowerCase().startsWith('video/');
  bool get isImage => type.toLowerCase().startsWith('image/');
  bool get hasGps =>
      latitude != null &&
      longitude != null &&
      latitude!.isFinite &&
      longitude!.isFinite;
}

class ProjectEvidenceModel {
  const ProjectEvidenceModel({
    required this.id,
    required this.url,
    required this.type,
    this.note,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    this.capturedAt,
    this.uploadedAt,
  });

  final String id;
  final String url;
  final String type;
  final String? note;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;
  final DateTime? capturedAt;
  final DateTime? uploadedAt;

  factory ProjectEvidenceModel.fromJson(Map<String, dynamic> json) =>
      ProjectEvidenceModel(
        id: json['id'] as String,
        url: ApiEndpoints.resolvePublicMediaUrl(json['url'] as String),
        type: json['type'] as String? ?? 'image/jpeg',
        note: json['note'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        gpsAccuracy: (json['gpsAccuracy'] as num?)?.toDouble(),
        capturedAt: json['capturedAt'] == null
            ? null
            : DateTime.tryParse(json['capturedAt'].toString()),
        uploadedAt: json['uploadedAt'] == null
            ? null
            : DateTime.tryParse(json['uploadedAt'].toString()),
      );
}

class ProjectChecklistItemModel {
  const ProjectChecklistItemModel({
    required this.id,
    required this.label,
    required this.done,
    required this.requiresPhoto,
    this.photoUrl,
    required this.order,
  });

  final String id;
  final String label;
  final bool done;
  final bool requiresPhoto;
  final String? photoUrl;
  final int order;

  factory ProjectChecklistItemModel.fromJson(Map<String, dynamic> json) =>
      ProjectChecklistItemModel(
        id: json['id'] as String? ??
            'item-${DateTime.now().millisecondsSinceEpoch}',
        label: (json['label'] as String? ?? '').trim(),
        done: json['done'] == true,
        requiresPhoto: json['requiresPhoto'] == true,
        photoUrl: json['photoUrl'] as String?,
        order: (json['order'] as num?)?.toInt() ?? 0,
      );
}

class PhaseModel {
  const PhaseModel({
    required this.id,
    required this.projectId,
    required this.name,
    required this.status,
    required this.order,
    required this.amount,
    this.reworkReason,
    this.evidences = const [],
    this.assignedWorkerName,
    this.assignedWorkerAvatarUrl,
  });

  final String id;
  final String projectId;
  final String name;
  final String status;
  final int order;
  final double amount;
  final String? reworkReason;
  final List<EvidenceModel> evidences;
  final String? assignedWorkerName;
  final String? assignedWorkerAvatarUrl;

  factory PhaseModel.fromJson(Map<String, dynamic> json) => PhaseModel(
        id: json['id'] as String,
        projectId: json['projectId'] as String? ?? '',
        name: json['name'] as String,
        status: json['status'] as String,
        order: json['order'] as int,
        amount: double.tryParse(json['amount'].toString()) ?? 0.0,
        reworkReason: json['reworkReason'] as String?,
        evidences: (json['evidences'] as List<dynamic>? ?? [])
            .map((e) => EvidenceModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        assignedWorkerName: json['assignedWorker']?['user']?['name'] as String?,
        assignedWorkerAvatarUrl:
            json['assignedWorker']?['user']?['avatarUrl'] as String?,
      );
}

class PhaseSignatureModel {
  const PhaseSignatureModel({
    required this.id,
    required this.signatureData,
    required this.signerName,
    required this.signerRole,
    required this.signedAt,
  });

  final String id;
  final String signatureData;
  final String signerName;
  final String signerRole;
  final DateTime? signedAt;

  factory PhaseSignatureModel.fromJson(Map<String, dynamic> json) =>
      PhaseSignatureModel(
        id: json['id'] as String? ?? '',
        signatureData: json['signatureData'] as String? ?? '',
        signerName: json['signerName'] as String? ?? '',
        signerRole: json['signerRole'] as String? ?? '',
        signedAt: json['signedAt'] == null
            ? null
            : DateTime.tryParse(json['signedAt'].toString()),
      );
}

final phaseDetailProvider =
    FutureProvider.family<PhaseModel, String>((ref, phaseId) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.phaseById(phaseId));
  return PhaseModel.fromJson(res.data as Map<String, dynamic>);
});

final projectDirectEvidencesProvider = FutureProvider.family
    .autoDispose<List<ProjectEvidenceModel>, String>((ref, projectId) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.projectEvidences(projectId));
  final raw = res.data as List<dynamic>? ?? [];
  final items = raw
      .map((e) => ProjectEvidenceModel.fromJson(e as Map<String, dynamic>))
      .toList();
  items.sort((a, b) {
    final at =
        a.capturedAt ?? a.uploadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bt =
        b.capturedAt ?? b.uploadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return bt.compareTo(at);
  });
  return items;
});

final projectChecklistProvider = FutureProvider.family
    .autoDispose<List<ProjectChecklistItemModel>, String>(
        (ref, projectId) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.projectChecklist(projectId));
  final raw =
      (res.data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
  final items = raw
      .map((e) => ProjectChecklistItemModel.fromJson(e as Map<String, dynamic>))
      .where((e) => e.label.isNotEmpty)
      .toList();
  items.sort((a, b) => a.order.compareTo(b.order));
  return items;
});

final phaseSignaturesProvider =
    FutureProvider.family<List<PhaseSignatureModel>, String>(
        (ref, phaseId) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio
      .get(ApiEndpoints.entitySignatures('PHASE_VALIDATION', phaseId));
  final raw = res.data as List<dynamic>? ?? [];
  return raw
      .map((e) => PhaseSignatureModel.fromJson(e as Map<String, dynamic>))
      .where((e) => e.id.isNotEmpty)
      .toList();
});

class PhaseSignatureNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> sign({
    required String phaseId,
    required String signerName,
    required String signatureData,
  }) async {
    state = const AsyncLoading();
    try {
      final api = ref.read(apiClientProvider);
      await api.dio.post(
        ApiEndpoints.signatures,
        data: {
          'entityType': 'PHASE_VALIDATION',
          'entityId': phaseId,
          'signerName': signerName.trim(),
          'signerRole': 'client',
          'signatureData': signatureData,
        },
      );
      ref.invalidate(phaseSignaturesProvider(phaseId));
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }
}

final phaseSignatureProvider =
    AsyncNotifierProvider<PhaseSignatureNotifier, void>(
  PhaseSignatureNotifier.new,
);
