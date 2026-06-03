import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http_parser/http_parser.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/multipart_upload.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';
import '../../core/sync/evidence_sync.dart';
import '../jobs/jobs_provider.dart';

/// Stable ids for the phase checklist (labels from app localizations in the UI).
const kPhaseChecklistKeys = <String>[
  'materials',
  'ppe',
  'work_started',
  'safety',
  'photo_doc',
];

class PhaseNotFoundException implements Exception {
  const PhaseNotFoundException();
}

class PhaseSubmitPreconditionException implements Exception {
  const PhaseSubmitPreconditionException();
}

class EvidenceDraftMedia {
  const EvidenceDraftMedia({
    required this.path,
    required this.mimeType,
    required this.createdAtMs,
  });

  final String path;
  final String mimeType;
  final int createdAtMs;

  bool get isImage => mimeType.startsWith('image/');
  bool get isVideo => mimeType.startsWith('video/');

  Map<String, dynamic> toJson() => {
        'path': path,
        'mimeType': mimeType,
        'createdAtMs': createdAtMs,
      };

  factory EvidenceDraftMedia.fromJson(Map<String, dynamic> json) =>
      EvidenceDraftMedia(
        path: json['path'] as String? ?? '',
        mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
        createdAtMs: (json['createdAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      );
}

class EvidenceDraft {
  const EvidenceDraft({
    this.photoPath,
    this.photoMimeType,
    this.videoPath,
    this.videoMimeType,
    this.gps,
    this.checklistState = const {},
    this.aiWalkthroughChecklist = const [],
    this.pendingMedia = const [],
  });

  final String? photoPath;
  final String? photoMimeType;
  final String? videoPath;
  final String? videoMimeType;
  final EvidenceGpsData? gps;
  final Map<String, bool> checklistState;
  final List<AiWalkthroughChecklistItem> aiWalkthroughChecklist;
  final List<EvidenceDraftMedia> pendingMedia;

  List<EvidenceDraftMedia> get normalizedMedia {
    if (pendingMedia.isNotEmpty) return pendingMedia;
    final out = <EvidenceDraftMedia>[];
    final now = DateTime.now().millisecondsSinceEpoch;
    if (photoPath != null && photoMimeType != null) {
      out.add(
        EvidenceDraftMedia(
          path: photoPath!,
          mimeType: photoMimeType!,
          createdAtMs: now,
        ),
      );
    }
    if (videoPath != null && videoMimeType != null) {
      out.add(
        EvidenceDraftMedia(
          path: videoPath!,
          mimeType: videoMimeType!,
          createdAtMs: now + 1,
        ),
      );
    }
    return out;
  }

  int get pendingImageCount => normalizedMedia.where((m) => m.isImage).length;
  int get pendingVideoCount => normalizedMedia.where((m) => m.isVideo).length;

  bool get hasRequiredMedia =>
      pendingImageCount >= 1 &&
      pendingVideoCount >= 1;

  EvidenceDraft copyWith({
    String? photoPath,
    String? photoMimeType,
    String? videoPath,
    String? videoMimeType,
    EvidenceGpsData? gps,
    Map<String, bool>? checklistState,
    List<AiWalkthroughChecklistItem>? aiWalkthroughChecklist,
    List<EvidenceDraftMedia>? pendingMedia,
    bool clearPhoto = false,
    bool clearVideo = false,
    bool clearGps = false,
    bool clearAiWalkthroughChecklist = false,
    bool clearPendingMedia = false,
  }) {
    return EvidenceDraft(
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      photoMimeType: clearPhoto ? null : (photoMimeType ?? this.photoMimeType),
      videoPath: clearVideo ? null : (videoPath ?? this.videoPath),
      videoMimeType: clearVideo ? null : (videoMimeType ?? this.videoMimeType),
      gps: clearGps ? null : (gps ?? this.gps),
      checklistState: checklistState ?? this.checklistState,
      aiWalkthroughChecklist: clearAiWalkthroughChecklist
          ? const []
          : (aiWalkthroughChecklist ?? this.aiWalkthroughChecklist),
      pendingMedia: clearPendingMedia
          ? const []
          : (pendingMedia ?? this.pendingMedia),
    );
  }
}

class AiWalkthroughChecklistItem {
  const AiWalkthroughChecklistItem({
    required this.label,
    required this.requiresPhoto,
    required this.checked,
  });

  final String label;
  final bool requiresPhoto;
  final bool checked;

  Map<String, dynamic> toJson() => {
        'label': label,
        'requiresPhoto': requiresPhoto,
        'checked': checked,
      };

  factory AiWalkthroughChecklistItem.fromJson(Map<String, dynamic> json) =>
      AiWalkthroughChecklistItem(
        label: (json['label'] as String? ?? '').trim(),
        requiresPhoto: json['requiresPhoto'] == true,
        checked: json['checked'] != false,
      );
}

class EvidenceGpsData {
  const EvidenceGpsData({
    required this.latitude,
    required this.longitude,
    this.gpsAccuracy,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double? gpsAccuracy;
  final DateTime capturedAt;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'gpsAccuracy': gpsAccuracy,
        'capturedAt': capturedAt.toIso8601String(),
      };

  factory EvidenceGpsData.fromJson(Map<String, dynamic> json) =>
      EvidenceGpsData(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        gpsAccuracy: json['gpsAccuracy'] == null
            ? null
            : (json['gpsAccuracy'] as num).toDouble(),
        capturedAt: DateTime.parse(json['capturedAt'] as String),
      );
}

class SubmitUploadProgress {
  const SubmitUploadProgress({
    required this.value,
    required this.stepLabel,
  });

  final double value;
  final String stepLabel;
}

// --- Models ---

class EvidenceModel {
  const EvidenceModel({
    required this.id,
    required this.url,
    required this.type,
    this.aiCaption,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    this.capturedAt,
  });
  final String id;
  final String url;
  final String type;
  final String? aiCaption;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;
  final DateTime? capturedAt;

  factory EvidenceModel.fromJson(Map<String, dynamic> json) => EvidenceModel(
        id: json['id'] as String,
        url: ApiEndpoints.resolvePublicMediaUrl(json['url'] as String),
        type: json['type'] as String? ?? 'photo',
        aiCaption: json['aiCaption'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        gpsAccuracy: (json['gpsAccuracy'] as num?)?.toDouble(),
        capturedAt: json['capturedAt'] == null
            ? null
            : DateTime.tryParse(json['capturedAt'].toString()),
      );

  bool get isVideo => type.startsWith('video/');
  bool get isImage => type.startsWith('image/');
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
    this.uploaderName,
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
  final String? uploaderName;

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
        uploaderName: (json['uploader'] as Map<String, dynamic>?)?['name']
            as String?,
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'done': done,
        'requiresPhoto': requiresPhoto,
        if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
        'order': order,
      };

  ProjectChecklistItemModel copyWith({
    String? id,
    String? label,
    bool? done,
    bool? requiresPhoto,
    String? photoUrl,
    int? order,
  }) =>
      ProjectChecklistItemModel(
        id: id ?? this.id,
        label: label ?? this.label,
        done: done ?? this.done,
        requiresPhoto: requiresPhoto ?? this.requiresPhoto,
        photoUrl: photoUrl ?? this.photoUrl,
        order: order ?? this.order,
      );
}

/// A member of a phase team.
class PhaseMember {
  const PhaseMember({
    required this.workerId,
    required this.name,
    this.avatarUrl,
    required this.role,
  });

  final String workerId;
  final String name;
  final String? avatarUrl;

  /// 'lead' | 'member'
  final String role;

  factory PhaseMember.fromJson(Map<String, dynamic> json) => PhaseMember(
        workerId: json['workerId'] as String? ?? '',
        name: json['name'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String?,
        role: json['role'] as String? ?? 'member',
      );
}

class PhaseExecutionModel {
  const PhaseExecutionModel({
    required this.id,
    required this.name,
    required this.status,
    required this.order,
    required this.amount,
    required this.projectId,
    this.reworkReason,
    this.rejectionComment,
    this.evidences = const [],
    this.checklistItems = const [],
    this.myRole,
    this.members = const [],
  });

  final String id;
  final String name;
  final String status;
  final int order;
  final double amount;
  final String projectId;
  final String? reworkReason;
  final String? rejectionComment;
  final List<EvidenceModel> evidences;
  final List<PhaseChecklistItemModel> checklistItems;

  /// Role of the currently logged-in worker on this phase.
  /// 'lead' | 'member' | null (null = legacy single-worker phase).
  final String? myRole;

  /// All active members of this phase's team. Empty for legacy 1:1 phases.
  final List<PhaseMember> members;

  /// Returns true if the logged-in worker can perform leader actions:
  /// submitting for inspection, uploading start/end evidence.
  /// Legacy phases (myRole == null) treat the single assigned worker as lead.
  bool get isLead => myRole == 'lead' || myRole == null;

  factory PhaseExecutionModel.fromJson(Map<String, dynamic> json) =>
      PhaseExecutionModel(
        id: json['id'] as String,
        name: json['name'] as String,
        status: json['status'] as String,
        order: json['order'] as int,
        amount: double.tryParse(json['amount'].toString()) ?? 0.0,
        projectId: json['projectId'] as String? ?? '',
        reworkReason: json['reworkReason'] as String?,
        rejectionComment: json['rejectionComment'] as String?,
        evidences: (json['evidences'] as List<dynamic>? ?? [])
            .map((e) => EvidenceModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        checklistItems: (json['checklistItems'] as List<dynamic>? ?? [])
            .map((e) =>
                PhaseChecklistItemModel.fromJson(e as Map<String, dynamic>))
            .where((e) => e.label.isNotEmpty)
            .take(5)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order)),
        myRole: json['myRole'] as String?,
        members: (json['members'] as List<dynamic>? ?? [])
            .map((e) => PhaseMember.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  int get imageEvidenceCount => evidences.where((e) => e.isImage).length;
  int get videoEvidenceCount => evidences.where((e) => e.isVideo).length;
  bool get hasRequiredEvidence =>
      imageEvidenceCount >= 1 && videoEvidenceCount >= 1;
  bool get meetsLegacyEvidenceRequirement => evidences.length >= 3;
  bool get canSubmit => hasRequiredEvidence || meetsLegacyEvidenceRequirement;
}

class PhaseChecklistItemModel {
  const PhaseChecklistItemModel({
    required this.key,
    required this.label,
    required this.requiresPhoto,
    required this.order,
  });

  final String key;
  final String label;
  final bool requiresPhoto;
  final int order;

  factory PhaseChecklistItemModel.fromJson(Map<String, dynamic> json) {
    final label = (json['label'] as String? ?? '').trim();
    final order = (json['order'] as num?)?.toInt() ?? 0;
    final keyBase = label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final key = keyBase.isNotEmpty ? '$keyBase-$order' : 'item-$order';
    return PhaseChecklistItemModel(
      key: key,
      label: label,
      requiresPhoto: json['requiresPhoto'] == true,
      order: order,
    );
  }
}

class AiChecklistItem {
  const AiChecklistItem({
    required this.label,
    required this.requiresPhoto,
    required this.order,
  });

  final String label;
  final bool requiresPhoto;
  final int order;

  factory AiChecklistItem.fromJson(Map<String, dynamic> json) =>
      AiChecklistItem(
        label: (json['label'] as String? ?? '').trim(),
        requiresPhoto: json['requiresPhoto'] == true,
        order: (json['order'] as num?)?.toInt() ?? 0,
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

// --- Providers ---

final phaseExecutionProvider =
    FutureProvider.family<PhaseExecutionModel?, String>((ref, phaseId) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<PhaseExecutionModel>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:execution:phase:$phaseId',
    freshness: const Duration(minutes: 2),
    fetch: () async {
      final res = await api.dio.get(ApiEndpoints.phaseById(phaseId));
      return PhaseExecutionModel.fromJson(res.data as Map<String, dynamic>);
    },
    decode: (json) => PhaseExecutionModel.fromJson(json as Map<String, dynamic>),
    encode: (phase) => {
      'id': phase.id,
      'name': phase.name,
      'status': phase.status,
      'order': phase.order,
      'amount': phase.amount,
      'projectId': phase.projectId,
      'reworkReason': phase.reworkReason,
      'evidences': phase.evidences
          .map(
            (e) => {
              'id': e.id,
              'url': e.url,
              'type': e.type,
              'aiCaption': e.aiCaption,
              'latitude': e.latitude,
              'longitude': e.longitude,
              'gpsAccuracy': e.gpsAccuracy,
              'capturedAt': e.capturedAt?.toIso8601String(),
            },
          )
          .toList(),
      'checklistItems': phase.checklistItems
          .map(
            (c) => {
              'label': c.label,
              'requiresPhoto': c.requiresPhoto,
              'order': c.order,
            },
          )
          .toList(),
      'myRole': phase.myRole,
      'members': phase.members
          .map(
            (m) => {
              'workerId': m.workerId,
              'name': m.name,
              'avatarUrl': m.avatarUrl,
              'role': m.role,
            },
          )
          .toList(),
    },
  );
  return result.data;
});

final aiChecklistProvider =
    FutureProvider.family<List<AiChecklistItem>, String>((ref, phaseId) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<AiChecklistItem>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:execution:aiChecklist:$phaseId',
    freshness: const Duration(hours: 6),
    fetch: () async {
      final res = await api.dio.post(ApiEndpoints.phaseAiChecklist(phaseId));
      final raw =
          (res.data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
      final parsed = raw
          .map((e) => AiChecklistItem.fromJson(e as Map<String, dynamic>))
          .where((e) => e.label.isNotEmpty)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      return parsed;
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => AiChecklistItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (items) => items
        .map(
          (e) => {
            'label': e.label,
            'requiresPhoto': e.requiresPhoto,
            'order': e.order,
          },
        )
        .toList(),
  );
  return result.data;
});

final phaseSignaturesProvider =
    FutureProvider.family<List<PhaseSignatureModel>, String>((ref, phaseId) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<PhaseSignatureModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:execution:signatures:$phaseId',
    freshness: const Duration(minutes: 5),
    fetch: () async {
      final res = await api.dio
          .get(ApiEndpoints.entitySignatures('PHASE_VALIDATION', phaseId));
      final raw = res.data as List<dynamic>? ?? [];
      return raw
          .map((e) => PhaseSignatureModel.fromJson(e as Map<String, dynamic>))
          .where((e) => e.id.isNotEmpty)
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => PhaseSignatureModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (items) => items
        .map(
          (e) => {
            'id': e.id,
            'signatureData': e.signatureData,
            'signerName': e.signerName,
            'signerRole': e.signerRole,
            'signedAt': e.signedAt?.toIso8601String(),
          },
        )
        .toList(),
  );
  return result.data;
});

class PhaseSignatureSubmitNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> signPhase({
    required String phaseId,
    required String signerName,
    required String signatureData,
  }) async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(evidenceLocalRepositoryProvider);
      await repo.enqueueAction(
        idPrefix: phaseId,
        actionType: EvidenceOutboxActionType.phaseSignature,
        entityId: phaseId,
        payload: {
          'signerName': signerName.trim(),
          'signerRole': 'worker',
          'signatureData': signatureData,
        },
      );
      ref.read(evidenceSyncServiceProvider).flushQueue();
      ref.invalidate(phaseSignaturesProvider(phaseId));
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }
}

final phaseSignatureSubmitProvider =
    AsyncNotifierProvider<PhaseSignatureSubmitNotifier, void>(
      PhaseSignatureSubmitNotifier.new,
    );

/// Agrupa fases atribuídas ao worker (`assignedToMe=true`), por projeto.
/// Considera fases nos status: pending, in_progress (fases ainda em curso).
class JobPhasesGroup {
  const JobPhasesGroup({required this.job, required this.myPhases});

  final JobModel job;

  /// Subconjunto do projeto visível para este worker (backend filtra por `assignedWorkerId`).
  final List<JobPhaseModel> myPhases;
}

const _activePhaseStatuses = {
  'pending',
  'in_progress',
};

Future<List<JobPhaseModel>> fetchMyPhasesForProject(
  ApiClient api,
  String projectId,
) async {
  final res = await api.dio.get(
    ApiEndpoints.projectPhases(projectId),
    queryParameters: {'assignedToMe': 'true'},
  );
  final raw = res.data as List<dynamic>? ?? [];
  return raw
      .map((e) => JobPhaseModel.fromJson(e as Map<String, dynamic>))
      .toList();
}

/// Fases do projeto visíveis para o worker atual (endpoint `assignedToMe=true`).
final myPhasesProvider =
    FutureProvider.family<List<JobPhaseModel>, String>((ref, projectId) async {
  final api = ref.watch(apiClientProvider);
  return fetchMyPhasesForProject(api, projectId);
});

final projectDirectEvidencesProvider = FutureProvider.family
    .autoDispose<List<ProjectEvidenceModel>, String>((ref, projectId) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.projectEvidences(projectId));
  final raw = res.data as List<dynamic>? ?? [];
  return raw
      .map((e) => ProjectEvidenceModel.fromJson(e as Map<String, dynamic>))
      .toList();
});

final projectChecklistProvider = FutureProvider.family
    .autoDispose<List<ProjectChecklistItemModel>, String>((ref, projectId) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.projectChecklist(projectId));
  final raw = (res.data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
  return raw
      .map((e) => ProjectChecklistItemModel.fromJson(e as Map<String, dynamic>))
      .where((e) => e.label.isNotEmpty)
      .toList()
    ..sort((a, b) => a.order.compareTo(b.order));
});

class ProjectChecklistUpdateNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveChecklist(
    String projectId,
    List<ProjectChecklistItemModel> items,
  ) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);
      await api.dio.patch(
        ApiEndpoints.projectChecklist(projectId),
        data: {'items': items.map((e) => e.toJson()).toList()},
      );
      ref.invalidate(projectChecklistProvider(projectId));
    });
  }
}

final projectChecklistUpdateProvider =
    AsyncNotifierProvider<ProjectChecklistUpdateNotifier, void>(
      ProjectChecklistUpdateNotifier.new,
    );

class ProjectEvidenceUploadNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> uploadEvidence(
    String projectId,
    String filePath,
    String mimeType, {
    EvidenceGpsData? gps,
    String? note,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);

      final parts = mimeType.split('/');
      final mediaType = parts.length == 2
          ? MediaType(parts[0], parts[1])
          : MediaType('application', 'octet-stream');
      final fileName = filePath.split(RegExp(r'[\\/]')).last;

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: fileName,
          contentType: mediaType,
        ),
        if (gps != null) 'latitude': gps.latitude,
        if (gps != null) 'longitude': gps.longitude,
        if (gps?.gpsAccuracy != null) 'gpsAccuracy': gps!.gpsAccuracy,
        if (gps != null) 'capturedAt': gps.capturedAt.toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      });

      await postMultipartWithRetries(
        dio: api.dio,
        path: ApiEndpoints.projectEvidences(projectId),
        data: formData,
        onSendProgress: onSendProgress,
      );

      ref.invalidate(projectDirectEvidencesProvider(projectId));
      ref.invalidate(workerJobsProvider);
      ref.invalidate(jobDetailProvider(projectId));
    });
  }
}

final projectEvidenceUploadProvider =
    AsyncNotifierProvider<ProjectEvidenceUploadNotifier, void>(
      ProjectEvidenceUploadNotifier.new,
    );

final activePhasesProvider = FutureProvider<List<JobPhasesGroup>>((ref) async {
  final jobs = await ref.watch(activeJobsProvider.future);
  final api = ref.read(apiClientProvider);
  final groups = <JobPhasesGroup>[];
  for (final j in jobs) {
    if (j.status != 'in_execution') continue;
    final myPhases = await fetchMyPhasesForProject(api, j.id);
    final visibleActive = myPhases
        .where((p) => _activePhaseStatuses.contains(p.status))
        .toList();
    if (visibleActive.isNotEmpty) {
      groups.add(JobPhasesGroup(job: j, myPhases: myPhases));
    }
  }
  return groups;
});

// --- Evidence upload notifier ---

class EvidenceUploadNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Faz upload de uma evidência via multipart/form-data.
  /// Backend espera o campo 'file' com o binário.
  Future<void> uploadEvidence(
    String phaseId,
    String filePath,
    String mimeType, {
    EvidenceGpsData? gps,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);

      final parts = mimeType.split('/');
      final mediaType = parts.length == 2
          ? MediaType(parts[0], parts[1])
          : MediaType('application', 'octet-stream');

      final fileName = filePath.split(RegExp(r'[\\/]')).last;

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: fileName,
          contentType: mediaType,
        ),
        if (gps != null) 'latitude': gps.latitude,
        if (gps != null) 'longitude': gps.longitude,
        if (gps?.gpsAccuracy != null) 'gpsAccuracy': gps!.gpsAccuracy,
        if (gps != null) 'capturedAt': gps.capturedAt.toIso8601String(),
      });

      await postMultipartWithRetries(
        dio: api.dio,
        path: ApiEndpoints.phaseEvidence(phaseId),
        data: formData,
        onSendProgress: onSendProgress,
      );

      final phaseSnap = await ref.read(phaseExecutionProvider(phaseId).future);

      // Invalida caches: a fase, o dashboard de execução e os jobs ativos.
      ref.invalidate(phaseExecutionProvider(phaseId));
      final pid = phaseSnap?.projectId;
      if (pid != null && pid.isNotEmpty) {
        ref.invalidate(myPhasesProvider(pid));
      }
      ref.invalidate(activePhasesProvider);
      ref.invalidate(workerJobsProvider);
    });
  }
}

final evidenceUploadProvider =
    AsyncNotifierProvider<EvidenceUploadNotifier, void>(
        EvidenceUploadNotifier.new);

class EvidenceDraftNotifier extends StateNotifier<EvidenceDraft> {
  EvidenceDraftNotifier(this._phaseId, this._repo)
      : super(const EvidenceDraft()) {
    _hydrate();
  }

  final String _phaseId;
  final EvidenceLocalRepository _repo;

  Future<void> _hydrate() async {
    state = await _repo.readDraft(_phaseId);
  }

  void setPhoto({
    required String path,
    required String mimeType,
  }) {
    final filtered = state.normalizedMedia
        .where((m) => !(m.path == path && m.mimeType == mimeType))
        .toList();
    filtered.add(
      EvidenceDraftMedia(
        path: path,
        mimeType: mimeType,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    state = state.copyWith(
      photoPath: path,
      photoMimeType: mimeType,
      pendingMedia: filtered,
    );
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void clearPhoto() {
    final remaining = state.normalizedMedia.where((m) => !m.isImage).toList();
    final imageList = remaining.where((m) => m.isImage).toList();
    final firstPhoto = imageList.isNotEmpty ? imageList.first : null;
    state = state.copyWith(
      clearPhoto: firstPhoto == null,
      photoPath: firstPhoto?.path,
      photoMimeType: firstPhoto?.mimeType,
      pendingMedia: remaining,
    );
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void setVideo({
    required String path,
    required String mimeType,
  }) {
    final filtered = state.normalizedMedia
        .where((m) => !(m.path == path && m.mimeType == mimeType))
        .toList();
    filtered.add(
      EvidenceDraftMedia(
        path: path,
        mimeType: mimeType,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    state = state.copyWith(
      videoPath: path,
      videoMimeType: mimeType,
      pendingMedia: filtered,
    );
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void clearVideo() {
    final remaining = state.normalizedMedia.where((m) => !m.isVideo).toList();
    final videoList = remaining.where((m) => m.isVideo).toList();
    final firstVideo = videoList.isNotEmpty ? videoList.first : null;
    state = state.copyWith(
      clearVideo: firstVideo == null,
      videoPath: firstVideo?.path,
      videoMimeType: firstVideo?.mimeType,
      pendingMedia: remaining,
    );
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void removeMediaAt(int index) {
    final list = [...state.normalizedMedia];
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    final imageList = list.where((m) => m.isImage).toList();
    final videoList = list.where((m) => m.isVideo).toList();
    final firstPhoto = imageList.isNotEmpty ? imageList.first : null;
    final firstVideo = videoList.isNotEmpty ? videoList.first : null;
    state = state.copyWith(
      photoPath: firstPhoto?.path,
      photoMimeType: firstPhoto?.mimeType,
      videoPath: firstVideo?.path,
      videoMimeType: firstVideo?.mimeType,
      clearPhoto: firstPhoto == null,
      clearVideo: firstVideo == null,
      pendingMedia: list,
    );
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void clearAll() {
    state = const EvidenceDraft();
    unawaited(_repo.clearDraft(_phaseId));
  }

  void setGps(EvidenceGpsData gps) {
    state = state.copyWith(gps: gps);
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void clearGps() {
    state = state.copyWith(clearGps: true);
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void setAiWalkthroughChecklist(List<AiWalkthroughChecklistItem> items) {
    state = state.copyWith(aiWalkthroughChecklist: items);
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void toggleAiWalkthroughChecklistItem(int index) {
    if (index < 0 || index >= state.aiWalkthroughChecklist.length) return;
    final updated = [...state.aiWalkthroughChecklist];
    final current = updated[index];
    updated[index] = AiWalkthroughChecklistItem(
      label: current.label,
      requiresPhoto: current.requiresPhoto,
      checked: !current.checked,
    );
    state = state.copyWith(aiWalkthroughChecklist: updated);
    unawaited(_repo.saveDraft(_phaseId, state));
  }

  void clearAiWalkthroughChecklist() {
    state = state.copyWith(clearAiWalkthroughChecklist: true);
    unawaited(_repo.saveDraft(_phaseId, state));
  }
}

final evidenceDraftProvider = StateNotifierProvider.autoDispose
    .family<EvidenceDraftNotifier, EvidenceDraft, String>(
        (ref, phaseId) => EvidenceDraftNotifier(
              phaseId,
              ref.watch(evidenceLocalRepositoryProvider),
            ));

final phaseSubmitProgressProvider = StateProvider.autoDispose
    .family<SubmitUploadProgress?, String>((ref, phaseId) => null);

class PhaseOutboxStatus {
  const PhaseOutboxStatus({
    required this.pendingCount,
    required this.failedCount,
    required this.inProgress,
  });

  final int pendingCount;
  final int failedCount;
  final bool inProgress;

  bool get hasPending => pendingCount > 0;
  bool get hasFailed => failedCount > 0;
}

final phaseOutboxStatusProvider = FutureProvider.autoDispose
    .family<PhaseOutboxStatus, String>((ref, phaseId) async {
  final repo = ref.watch(evidenceLocalRepositoryProvider);
  final all = await repo.listOutbox();
  final relevant = all.where((e) => e.phaseId == phaseId).toList();
  final pending = relevant
      .where((e) =>
          e.state == EvidenceOutboxState.pending ||
          e.state == EvidenceOutboxState.retryWait)
      .length;
  final failed = relevant
      .where((e) => e.state == EvidenceOutboxState.failedPermanent)
      .length;
  final inProgress =
      relevant.any((e) => e.state == EvidenceOutboxState.inProgress);
  return PhaseOutboxStatus(
    pendingCount: pending,
    failedCount: failed,
    inProgress: inProgress,
  );
});

const _kProjectBarUploadTypes = <EvidenceOutboxActionType>{
  EvidenceOutboxActionType.uploadPhoto,
  EvidenceOutboxActionType.uploadVideo,
  EvidenceOutboxActionType.uploadProjectPhoto,
  EvidenceOutboxActionType.uploadProjectVideo,
  EvidenceOutboxActionType.uploadProjectDocument,
};

/// Upload queue scoped to a project: project-level outbox rows + all phases of the job.
class ProjectUploadOutboxStatus {
  const ProjectUploadOutboxStatus({
    required this.activeCount,
    required this.failedCount,
    this.progressDone,
    this.progressTotal,
  });

  /// pending + inProgress + retryWait
  final int activeCount;
  final int failedCount;
  final int? progressDone;
  final int? progressTotal;

  bool get showBar => activeCount > 0 || failedCount > 0;

  double? get progressValue {
    final t = progressTotal;
    final d = progressDone;
    if (t == null || t <= 0 || d == null) return null;
    return d.clamp(0, t) / t;
  }
}

final projectOutboxStatusProvider = FutureProvider.autoDispose
    .family<ProjectUploadOutboxStatus, String>((ref, projectId) async {
  final repo = ref.watch(evidenceLocalRepositoryProvider);
  final job = await ref.watch(jobDetailProvider(projectId).future);
  final phaseIds = job.phases.map((e) => e.id).toSet();
  final all = await repo.listOutbox();

  final relevant = all.where((e) {
    if (!_kProjectBarUploadTypes.contains(e.actionType)) return false;
    if (e.entityId == projectId) return true;
    return phaseIds.contains(e.entityId);
  }).toList();

  var activeCount = 0;
  var failedCount = 0;
  for (final e in relevant) {
    switch (e.state) {
      case EvidenceOutboxState.pending:
      case EvidenceOutboxState.inProgress:
      case EvidenceOutboxState.retryWait:
        activeCount++;
        break;
      case EvidenceOutboxState.failedPermanent:
        failedCount++;
        break;
      case EvidenceOutboxState.completed:
        break;
    }
  }

  int? targetBatchId;
  for (final e in relevant) {
    final raw = e.payload['camBatchId'];
    if (raw is! int) continue;
    final busy = e.state == EvidenceOutboxState.pending ||
        e.state == EvidenceOutboxState.inProgress ||
        e.state == EvidenceOutboxState.retryWait;
    if (busy) {
      if (targetBatchId == null || raw > targetBatchId) {
        targetBatchId = raw;
      }
    }
  }

  int? progressTotal;
  int? progressDone;
  if (targetBatchId != null) {
    final batchItems = relevant
        .where((e) => e.payload['camBatchId'] == targetBatchId)
        .toList();
    for (final e in batchItems) {
      final t = e.payload['camBatchSize'];
      if (t is int) {
        progressTotal = t;
        break;
      }
    }
    progressDone = batchItems
        .where((e) => e.state == EvidenceOutboxState.completed)
        .length;
  }

  return ProjectUploadOutboxStatus(
    activeCount: activeCount,
    failedCount: failedCount,
    progressDone: progressDone,
    progressTotal: progressTotal,
  );
});

// --- Start phase (pending → in_progress) ---

class StartPhaseNotifier extends AutoDisposeFamilyAsyncNotifier<void, String> {
  late final String _phaseId;

  @override
  void build(String arg) {
    _phaseId = arg;
  }

  Future<void> startPhase() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(evidenceLocalRepositoryProvider);
      // Read projectId from cached state synchronously — avoids awaiting a
      // future that flushQueue() may invalidate mid-flight, which would cause
      // Riverpod's internal Completer to throw "Future already completed".
      final pid = ref.read(phaseExecutionProvider(_phaseId)).valueOrNull?.projectId;
      await repo.enqueueAction(
        idPrefix: _phaseId,
        actionType: EvidenceOutboxActionType.startPhase,
        entityId: _phaseId,
      );
      // Await flushQueue so the PATCH completes before AsyncLoading is cleared.
      // Cache eviction + invalidation happen inside _onActionCompleted, so the
      // phase card shows in_progress as soon as the button spinner disappears.
      await ref.read(evidenceSyncServiceProvider).flushQueue();
      ref.invalidate(phaseExecutionProvider(_phaseId));
      if (pid != null && pid.isNotEmpty) {
        ref.invalidate(myPhasesProvider(pid));
      }
      ref.invalidate(activePhasesProvider);
      ref.invalidate(workerJobsProvider);
    });
  }
}

final startPhaseProvider = AsyncNotifierProvider.autoDispose
    .family<StartPhaseNotifier, void, String>(StartPhaseNotifier.new);

// --- Marcar fase como concluída (in_progress → completed) ---

class PhaseSubmitNotifier extends AutoDisposeFamilyAsyncNotifier<void, String> {
  late final String _phaseId;

  @override
  void build(String arg) {
    _phaseId = arg;
  }

  Future<void> submitForReview() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(evidenceLocalRepositoryProvider);
      final sync = ref.read(evidenceSyncServiceProvider);
      final draft = ref.read(evidenceDraftProvider(_phaseId));
      final progress = ref.read(phaseSubmitProgressProvider(_phaseId).notifier);

      // Garante que o cache da fase está atualizado antes de calcular a transição.
      // Evict do cache local primeiro para que cachedRemote busque do servidor
      // em vez de retornar o snapshot de 2 min (que pode ter status 'pending').
      await ref.read(localDbProvider).evictApiCacheKey(
            'worker:execution:phase:$_phaseId',
          );
      ref.invalidate(phaseExecutionProvider(_phaseId));
      final phase = await ref.read(phaseExecutionProvider(_phaseId).future);

      if (phase == null) {
        throw const PhaseNotFoundException();
      }

      // Com mídias selecionadas localmente, o submit faz upload e conclui
      // a transição para revisão em uma única ação do usuário.
      final canSubmitWithDraft =
          phase.status == 'in_progress' && draft.hasRequiredMedia;
      final canSubmitWithServerEvidence =
          phase.status == 'in_progress' && phase.canSubmit;

      if (!canSubmitWithDraft && !canSubmitWithServerEvidence) {
        throw const PhaseSubmitPreconditionException();
      }

      progress.state = const SubmitUploadProgress(
        value: 0,
        stepLabel: 'queueing',
      );
      if (canSubmitWithDraft) {
        await repo.enqueueSubmission(_phaseId, draft);
      } else {
        final now = DateTime.now().millisecondsSinceEpoch;
        final all = await repo.listOutbox();
        all.add(
          EvidenceOutboxItem(
            id: '${_phaseId}_submit_$now',
            entityId: _phaseId,
            actionType: EvidenceOutboxActionType.submitUnderReview,
            state: EvidenceOutboxState.pending,
            attemptCount: 0,
            createdAtMs: now,
            updatedAtMs: now,
            idempotencyKey: 'submit-$now',
          ),
        );
        await repo.saveOutbox(all);
      }
      await sync.flushQueue();

      progress.state = null;
      ref.invalidate(phaseOutboxStatusProvider(_phaseId));
      ref.invalidate(phaseExecutionProvider(_phaseId));
      final pid = phase.projectId;
      if (pid.isNotEmpty) {
        ref.invalidate(myPhasesProvider(pid));
      }
      ref.invalidate(activePhasesProvider);
      ref.invalidate(workerJobsProvider);
    });
    if (state is AsyncError) {
      ref.read(phaseSubmitProgressProvider(_phaseId).notifier).state = null;
    }
  }
}

final phaseSubmitProvider = AsyncNotifierProvider.autoDispose
    .family<PhaseSubmitNotifier, void, String>(PhaseSubmitNotifier.new);

// --- Checklist state (local only) ---

final checklistProvider = StateNotifierProvider.autoDispose
    .family<ChecklistNotifier, Map<String, bool>, String>((ref, phaseId) =>
        ChecklistNotifier(phaseId, ref.watch(evidenceLocalRepositoryProvider)));

class ChecklistNotifier extends StateNotifier<Map<String, bool>> {
  ChecklistNotifier(this._phaseId, this._repo)
      : super({for (final k in kPhaseChecklistKeys) k: false}) {
    _hydrate();
  }

  final String _phaseId;
  final EvidenceLocalRepository _repo;

  Future<void> _hydrate() async {
    final draft = await _repo.readDraft(_phaseId);
    final persisted = draft.checklistState;
    if (persisted.isEmpty) return;
    state = Map<String, bool>.from(persisted);
  }

  void syncKeys(Iterable<String> keys) {
    final normalized = keys.where((k) => k.trim().isNotEmpty).toList();
    if (normalized.isEmpty) return;
    final current = state;
    final next = <String, bool>{
      for (final key in normalized) key: current[key] ?? false,
    };
    final sameLength = next.length == current.length;
    final sameValues = sameLength &&
        next.entries.every((entry) => current[entry.key] == entry.value);
    if (sameValues) return;
    state = next;
    unawaited(_save());
  }

  void toggle(String key) {
    state = {...state, key: !(state[key] ?? false)};
    unawaited(_save());
  }

  Future<void> _save() async {
    final draft = await _repo.readDraft(_phaseId);
    final updated = draft.copyWith(checklistState: state);
    await _repo.saveDraft(_phaseId, updated);
  }

  bool get allChecked => state.values.every((v) => v);
}
