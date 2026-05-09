import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';

const _cacheKeyJobsAvailable = 'worker:jobs:available';
const _cacheKeyJobsActive = 'worker:jobs:active';
String _cacheKeyJobDetail(String id) => 'worker:jobs:detail:$id';

Future<void> _evictJobCachesAfterMutation(
  LocalDb db,
  String projectId, {
  bool includeAvailable = false,
}) async {
  await db.evictApiCacheKey(_cacheKeyJobDetail(projectId));
  await db.evictApiCacheKey(_cacheKeyJobsActive);
  if (includeAvailable) {
    await db.evictApiCacheKey(_cacheKeyJobsAvailable);
  }
}

List<String> _workerLabelIdsFromJson(dynamic raw) {
  if (raw == null) return const [];
  if (raw is List) {
    return raw
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();
  }
  if (raw is String && raw.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList();
      }
    } catch (_) {}
  }
  return const [];
}

Future<void> patchProjectWorkerVisibleLabels(
  WidgetRef ref,
  String projectId,
  List<String> labelIds,
) async {
  final api = ref.read(apiClientProvider);
  await api.dio.patch(
    ApiEndpoints.projectWorkerVisibleLabels(projectId),
    data: {'labelIds': labelIds},
  );
  await _evictJobCachesAfterMutation(ref.read(localDbProvider), projectId);
  ref.invalidate(jobDetailProvider(projectId));
  ref.invalidate(activeJobsProvider);
}

/// Invalida cache local de jobs para o próximo load ir ao servidor (pull-to-refresh).
Future<void> evictWorkerJobsListCaches(WidgetRef ref) async {
  final db = ref.read(localDbProvider);
  await db.evictApiCacheKey(_cacheKeyJobsActive);
  await db.evictApiCacheKey(_cacheKeyJobsAvailable);
}

Future<void> evictWorkerJobDetailCache(WidgetRef ref, String projectId) async {
  await ref.read(localDbProvider).evictApiCacheKey(_cacheKeyJobDetail(projectId));
}

/// Accept job was called but the admin has not created a contract for this project yet.
class NoContractForProjectException implements Exception {
  const NoContractForProjectException();
}

// --- Models ---

/// Evidência mínima para capa do cartão (lista de projetos inclui isto por fase + diretas).
class JobCoverEvidence {
  const JobCoverEvidence({
    required this.id,
    required this.url,
    required this.type,
    this.uploadedAt,
    this.capturedAt,
  });

  final String id;
  final String url;
  final String type;
  final DateTime? uploadedAt;
  final DateTime? capturedAt;

  bool get isImage => type.startsWith('image/');
  bool get isVideo => type.startsWith('video/');

  factory JobCoverEvidence.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['url'];
    return JobCoverEvidence(
      id: json['id'] as String,
      url: rawUrl is String ? ApiEndpoints.resolvePublicMediaUrl(rawUrl) : '',
      type: json['type'] as String? ?? 'image/jpeg',
      uploadedAt: json['uploadedAt'] == null
          ? null
          : DateTime.tryParse(json['uploadedAt'].toString()),
      capturedAt: json['capturedAt'] == null
          ? null
          : DateTime.tryParse(json['capturedAt'].toString()),
    );
  }
}

Map<String, dynamic> _jobCoverEvidenceToJson(JobCoverEvidence e) => {
      'id': e.id,
      'url': e.url,
      'type': e.type,
      if (e.uploadedAt != null) 'uploadedAt': e.uploadedAt!.toIso8601String(),
      if (e.capturedAt != null) 'capturedAt': e.capturedAt!.toIso8601String(),
    };

/// Mais recente primeiro; prefere imagem, senão vídeo (igual ao app cliente).
JobCoverEvidence? firstCoverEvidenceForJob(JobModel job) {
  final candidates = <JobCoverEvidence>[
    ...job.phases.expand((p) => p.evidences),
    ...job.directEvidences,
  ];
  if (candidates.isEmpty) return null;

  DateTime stamp(JobCoverEvidence e) =>
      e.uploadedAt ??
      e.capturedAt ??
      DateTime.fromMillisecondsSinceEpoch(0);

  candidates.sort((a, b) => stamp(b).compareTo(stamp(a)));
  for (final e in candidates) {
    if (e.isImage) return e;
  }
  for (final e in candidates) {
    if (e.isVideo) return e;
  }
  return null;
}

class JobPhaseModel {
  const JobPhaseModel({
    required this.id,
    required this.name,
    required this.status,
    required this.order,
    required this.amount,
    this.evidences = const [],
  });

  final String id;
  final String name;
  final String status;
  final int order;
  final double amount;
  final List<JobCoverEvidence> evidences;

  factory JobPhaseModel.fromJson(Map<String, dynamic> json) => JobPhaseModel(
        id: json['id'] as String,
        name: json['name'] as String,
        status: json['status'] as String,
        order: json['order'] as int,
        amount: double.tryParse(json['amount'].toString()) ?? 0.0,
        evidences: (json['evidences'] as List<dynamic>? ?? [])
            .map(
              (e) => JobCoverEvidence.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
      );
}

class JobModel {
  const JobModel({
    required this.id,
    required this.title,
    required this.status,
    required this.budget,
    required this.location,
    this.deadline,
    this.phases = const [],
    this.description,
    this.matchScore,
    this.contractId,
    this.contractSignedAt,
    this.escrowStatus,
    this.assignmentRole,
    this.teamSize = 0,
    this.workerVisibleLabelIds = const [],
    this.directEvidences = const [],
  });

  final String id;
  final String title;
  final String status;
  final double budget;
  final String location;
  final DateTime? deadline;
  final List<JobPhaseModel> phases;
  final String? description;
  final int? matchScore;
  final String? contractId;
  final DateTime? contractSignedAt;
  final String? escrowStatus;

  /// `lead_worker` | `field_worker` | `supervisor` — papel deste worker no projeto.
  final String? assignmentRole;

  /// Workers únicos no projeto (assignments + contrato lead).
  final int teamSize;

  /// Etiquetas escolhidas pelo worker, persistidas no servidor (visíveis ao cliente).
  final List<String> workerVisibleLabelIds;

  /// Evidências ligadas ao projeto (não à fase); na UI de capa misturam-se com [phases].evidences.
  final List<JobCoverEvidence> directEvidences;

  factory JobModel.fromJson(Map<String, dynamic> json) {
    final contract = json['contract'] as Map<String, dynamic>?;
    final escrow = contract?['escrow'] as Map<String, dynamic>?;
    return JobModel(
      id: json['id'] as String,
      title: json['title'] as String,
      status: json['status'] as String,
      budget: double.tryParse(json['budget'].toString()) ?? 0.0,
      location: json['location'] as String? ?? '',
      deadline: json['deadline'] != null
          ? DateTime.tryParse(json['deadline'])
          : null,
      phases: (json['phases'] as List<dynamic>? ?? [])
          .map((p) => JobPhaseModel.fromJson(p as Map<String, dynamic>))
          .toList(),
      description: json['description'] as String?,
      matchScore: json['matchScore'] as int?,
      contractId: contract?['id'] as String?,
      contractSignedAt: contract?['signedAt'] != null
          ? DateTime.tryParse(contract!['signedAt'].toString())
          : null,
      escrowStatus: escrow?['status'] as String?,
      assignmentRole: json['assignmentRole'] as String?,
      teamSize: (json['teamSize'] as num?)?.toInt() ?? 0,
      workerVisibleLabelIds: _workerLabelIdsFromJson(
        json['workerVisibleLabelIds'],
      ),
      directEvidences: (json['directEvidences'] as List<dynamic>? ?? [])
          .map(
            (e) => JobCoverEvidence.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  double get totalAmount =>
      phases.fold(0.0, (sum, p) => sum + p.amount);

  int get completedPhases =>
      phases.where((p) => p.status == 'completed').length;

  /// Worker já assinou o contrato?
  bool get isSigned => contractSignedAt != null;

  bool get _isLeadAssignment =>
      assignmentRole == null || assignmentRole == 'lead_worker';

  /// Pode aceitar (assinar) o contrato?
  /// Inclui `active_escrow`: o cliente pode pagar antes do worker assinar; o
  /// backend então fica em escrow ativo até a assinatura disparar `in_execution`.
  /// Field/supervisor não assinam — admin já atribuiu via ProjectAssignment.
  bool get canAccept =>
      contractId != null &&
      !isSigned &&
      ['contract_signed', 'matched', 'active_escrow'].contains(status) &&
      _isLeadAssignment;

  /// Worker pode executar fases — basta estar atribuído ao projeto.
  bool get isExecuting =>
      !['draft', 'closed', 'rejected'].contains(status) &&
      assignmentRole != null;

  /// Contrato assinado + escrow confirmado, aguardando ativação do projeto.
  bool get awaitingStart => isSigned && status == 'active_escrow';

  /// Aguardando pagamento do cliente?
  bool get awaitingPayment =>
      isSigned && status == 'contract_signed' && escrowStatus == null;

  JobPhaseModel? get activePhase {
    try {
      return phases.firstWhere(
        (p) => p.status == 'in_progress',
      );
    } catch (_) {
      return null;
    }
  }
}

// --- Helper: backend retorna { data: [...], total, skip, take } ---

List<dynamic> _extractList(dynamic body) {
  if (body is List) return body;
  if (body is Map<String, dynamic>) {
    final data = body['data'];
    if (data is List) return data;
  }
  return const [];
}

// --- Available jobs provider (for matching candidates) ---

final availableJobsProvider = FutureProvider<List<JobModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<JobModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: _cacheKeyJobsAvailable,
    freshness: const Duration(minutes: 5),
    fetch: () async {
      final res = await api.dio.get(
        ApiEndpoints.projects,
        queryParameters: {'status': 'matched', 'noContract': true},
      );
      return _extractList(res.data)
          .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (jobs) => jobs
        .map(
          (j) => {
            'id': j.id,
            'title': j.title,
            'status': j.status,
            'budget': j.budget,
            'location': j.location,
            'deadline': j.deadline?.toIso8601String(),
            'description': j.description,
            'matchScore': j.matchScore,
            'workerVisibleLabelIds': j.workerVisibleLabelIds,
            'directEvidences':
                j.directEvidences.map(_jobCoverEvidenceToJson).toList(),
            'phases': j.phases
                .map(
                  (p) => {
                    'id': p.id,
                    'name': p.name,
                    'status': p.status,
                    'order': p.order,
                    'amount': p.amount,
                    'evidences': p.evidences.map(_jobCoverEvidenceToJson).toList(),
                  },
                )
                .toList(),
          },
        )
        .toList(),
  );
  return result.data;
});

// --- Active worker jobs ---
// Inclui contract_signed (worker pode aceitar) + active_escrow + in_execution

final activeJobsProvider = FutureProvider<List<JobModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<JobModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: _cacheKeyJobsActive,
    freshness: const Duration(seconds: 300),
    fetch: () async {
      final res = await api.dio.get(
        ApiEndpoints.projects,
        queryParameters: {'workerJobs': true},
      );
      return _extractList(res.data)
          .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
          .where((j) {
            const active = [
              'contract_signed',
              'active_escrow',
              'in_execution',
            ];
            if (active.contains(j.status)) return true;
            return j.status == 'matched' &&
                j.assignmentRole != null &&
                j.contractId == null;
          })
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (jobs) => jobs
        .map(
          (j) => {
            'id': j.id,
            'title': j.title,
            'status': j.status,
            'budget': j.budget,
            'location': j.location,
            'deadline': j.deadline?.toIso8601String(),
            'description': j.description,
            'matchScore': j.matchScore,
            'assignmentRole': j.assignmentRole,
            'teamSize': j.teamSize,
            'workerVisibleLabelIds': j.workerVisibleLabelIds,
            'directEvidences':
                j.directEvidences.map(_jobCoverEvidenceToJson).toList(),
            'phases': j.phases
                .map(
                  (p) => {
                    'id': p.id,
                    'name': p.name,
                    'status': p.status,
                    'order': p.order,
                    'amount': p.amount,
                    'evidences': p.evidences.map(_jobCoverEvidenceToJson).toList(),
                  },
                )
                .toList(),
          },
        )
        .toList(),
  );
  return result.data;
});

// --- Job detail ---

final jobDetailProvider =
    FutureProvider.family<JobModel, String>((ref, id) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<JobModel>(
    localDb: ref.read(localDbProvider),
    cacheKey: _cacheKeyJobDetail(id),
    freshness: const Duration(minutes: 3),
    fetch: () async {
      final res = await api.dio.get(ApiEndpoints.projectById(id));
      return JobModel.fromJson(res.data as Map<String, dynamic>);
    },
    decode: (json) => JobModel.fromJson(json as Map<String, dynamic>),
    encode: (job) => {
      'id': job.id,
      'title': job.title,
      'status': job.status,
      'budget': job.budget,
      'location': job.location,
      'deadline': job.deadline?.toIso8601String(),
      'description': job.description,
      'matchScore': job.matchScore,
      'assignmentRole': job.assignmentRole,
      'teamSize': job.teamSize,
      'workerVisibleLabelIds': job.workerVisibleLabelIds,
      'directEvidences':
          job.directEvidences.map(_jobCoverEvidenceToJson).toList(),
      'phases': job.phases
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'status': p.status,
              'order': p.order,
              'amount': p.amount,
              'evidences': p.evidences.map(_jobCoverEvidenceToJson).toList(),
            },
          )
          .toList(),
    },
  );
  return result.data;
});

// --- Accept / decline job ---

class JobActionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Lead worker assina o contrato quando existir. Field/supervisor já entram
  /// pelo assignment — sem assinatura; só atualiza caches.
  Future<void> acceptJob(String projectId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);

      final detailRes = await api.dio.get(ApiEndpoints.projectById(projectId));
      final job = JobModel.fromJson(detailRes.data as Map<String, dynamic>);

      final isLead =
          job.assignmentRole == null || job.assignmentRole == 'lead_worker';

      if (job.contractId != null && !job.isSigned && isLead) {
        await api.dio.post(ApiEndpoints.contractSign(job.contractId!));
      } else if (job.contractId == null && isLead) {
        throw const NoContractForProjectException();
      }

      await _evictJobCachesAfterMutation(
        ref.read(localDbProvider),
        projectId,
        includeAvailable: true,
      );
      ref.invalidate(availableJobsProvider);
      ref.invalidate(activeJobsProvider);
      ref.invalidate(jobDetailProvider(projectId));
    });
  }

  Future<void> declineJob(String projectId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      // Decline = report back to matching that worker is not interested
      // For MVP: simply marks worker as unavailable for this project
      // (no dedicated endpoint yet — placeholder)
      ref.invalidate(availableJobsProvider);
    });
  }
}

final jobActionProvider =
    AsyncNotifierProvider<JobActionNotifier, void>(JobActionNotifier.new);
