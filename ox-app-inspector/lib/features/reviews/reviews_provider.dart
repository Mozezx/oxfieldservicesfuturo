import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

// ─── Models ───────────────────────────────────────────────────────────────────

class PendingReviewPhase {
  const PendingReviewPhase({
    required this.id,
    required this.name,
    required this.status,
    required this.order,
    required this.amount,
    required this.projectId,
    required this.project,
    this.latitude,
    this.longitude,
    this.rejectionComment,
    this.evidences = const [],
    this.checklists = const [],
    this.assignedWorker,
  });

  final String id;
  final String name;
  final String status;
  final int order;
  final double amount;
  final String projectId;
  final ReviewProject project;
  final double? latitude;
  final double? longitude;
  final String? rejectionComment;
  final List<ReviewEvidence> evidences;
  final List<ReviewChecklistItem> checklists;
  final ReviewWorker? assignedWorker;

  String get thumbnailUrl {
    final img = evidences.firstWhere(
      (e) => e.type.startsWith('image/'),
      orElse: () => evidences.isNotEmpty ? evidences.first : const ReviewEvidence(id: '', url: '', type: ''),
    );
    return img.url;
  }

  factory PendingReviewPhase.fromJson(Map<String, dynamic> json) =>
      PendingReviewPhase(
        id: json['id'] as String,
        name: json['name'] as String,
        status: json['status'] as String,
        order: (json['order'] as num).toInt(),
        amount: double.tryParse(json['amount'].toString()) ?? 0.0,
        projectId: json['projectId'] as String,
        project: ReviewProject.fromJson(json['project'] as Map<String, dynamic>),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        rejectionComment: json['rejectionComment'] as String?,
        evidences: (json['evidences'] as List<dynamic>? ?? [])
            .map((e) => ReviewEvidence.fromJson(e as Map<String, dynamic>))
            .toList(),
        checklists: (json['checklists'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .expand(ReviewChecklistItem.fromChecklistGroup)
            .toList(),
        assignedWorker: json['assignedWorker'] != null
            ? ReviewWorker.fromJson(json['assignedWorker'] as Map<String, dynamic>)
            : null,
      );
}

class ReviewProject {
  const ReviewProject({
    required this.id,
    required this.title,
    this.address,
  });

  final String id;
  final String title;
  final String? address;

  factory ReviewProject.fromJson(Map<String, dynamic> json) => ReviewProject(
        id: json['id'] as String,
        title: json['title'] as String,
        address: json['location'] as String?,
      );
}

class ReviewEvidence {
  const ReviewEvidence({
    required this.id,
    required this.url,
    required this.type,
    this.latitude,
    this.longitude,
    this.uploadedAt,
  });

  final String id;
  final String url;
  final String type;
  final double? latitude;
  final double? longitude;
  final String? uploadedAt;

  bool get isImage => type.startsWith('image/');
  bool get isVideo => type.startsWith('video/');

  factory ReviewEvidence.fromJson(Map<String, dynamic> json) => ReviewEvidence(
        id: json['id'] as String,
        url: json['url'] as String,
        type: json['type'] as String? ?? 'image/jpeg',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        uploadedAt: json['uploadedAt'] as String?,
      );
}

class ReviewChecklistItem {
  const ReviewChecklistItem({
    required this.label,
    required this.order,
    this.requiresPhoto = false,
    this.done = false,
  });

  final String label;
  final int order;
  final bool requiresPhoto;
  final bool done;

  // Parses from a PhaseChecklist group: { id, items: [...], source }
  static List<ReviewChecklistItem> fromChecklistGroup(Map<String, dynamic> group) {
    final raw = group['items'];
    if (raw is! List) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((e) => ReviewChecklistItem(
              label: (e['label'] as String?) ?? '',
              order: (e['order'] as num?)?.toInt() ?? 0,
              requiresPhoto: e['requiresPhoto'] == true,
              done: e['done'] == true,
            ))
        .where((i) => i.label.isNotEmpty)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }
}

class ReviewWorker {
  const ReviewWorker({required this.id, this.name, this.avatarUrl});

  final String id;
  final String? name;
  final String? avatarUrl;

  factory ReviewWorker.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    return ReviewWorker(
      id: json['id'] as String,
      name: user?['name'] as String?,
      avatarUrl: user?['avatarUrl'] as String?,
    );
  }
}

// ─── Providers ────────────────────────────────────────────────────────────────

final pendingReviewsProvider =
    FutureProvider.autoDispose<List<PendingReviewPhase>>((ref) async {
  final api = ref.read(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.inspectorPendingReviews);
  final list = res.data as List<dynamic>;
  return list
      .map((e) => PendingReviewPhase.fromJson(e as Map<String, dynamic>))
      .toList();
});

final phaseReviewDetailProvider =
    FutureProvider.autoDispose.family<PendingReviewPhase, String>((ref, phaseId) async {
  // Tenta encontrar nos dados já carregados
  final allAsync = ref.watch(pendingReviewsProvider);
  if (allAsync is AsyncData<List<PendingReviewPhase>>) {
    final found = allAsync.value.where((p) => p.id == phaseId).toList();
    if (found.isNotEmpty) return found.first;
  }
  // Fallback: busca individualmente
  final api = ref.read(apiClientProvider);
  final res = await api.dio.get(ApiEndpoints.inspectorPendingReviews);
  final list = (res.data as List<dynamic>)
      .map((e) => PendingReviewPhase.fromJson(e as Map<String, dynamic>))
      .toList();
  return list.firstWhere((p) => p.id == phaseId);
});
