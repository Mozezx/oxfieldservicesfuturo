import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/sync/evidence_sync.dart';
import '../profile/profile_provider.dart';
import 'comment_voice_upload.dart';

class EvidenceCommentsRequest {
  const EvidenceCommentsRequest({
    required this.evidenceId,
    this.projectId,
  });

  final String evidenceId;
  final String? projectId;

  bool get isProjectEvidence =>
      projectId != null && projectId!.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EvidenceCommentsRequest &&
        other.evidenceId == evidenceId &&
        other.projectId == projectId;
  }

  @override
  int get hashCode => Object.hash(evidenceId, projectId);
}

class EvidenceCommentAuthor {
  const EvidenceCommentAuthor({
    required this.id,
    required this.name,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String? avatarUrl;

  factory EvidenceCommentAuthor.fromJson(Map<String, dynamic> json) =>
      EvidenceCommentAuthor(
        id: json['id'] as String? ?? '',
        name: (json['name'] as String?)?.trim().isNotEmpty == true
            ? (json['name'] as String).trim()
            : 'Usuario',
        avatarUrl: json['avatarUrl'] as String?,
      );
}

class EvidenceComment {
  const EvidenceComment({
    required this.id,
    required this.evidenceId,
    required this.authorId,
    required this.content,
    this.voiceUrl,
    this.transcript,
    required this.createdAt,
    required this.author,
  });

  final String id;
  final String evidenceId;
  final String authorId;
  final String content;
  final String? voiceUrl;
  final String? transcript;
  final DateTime createdAt;
  final EvidenceCommentAuthor author;

  factory EvidenceComment.fromJson(Map<String, dynamic> json) =>
      EvidenceComment(
        id: json['id'] as String? ?? '',
        evidenceId: json['evidenceId'] as String? ?? '',
        authorId: json['authorId'] as String? ?? '',
        content: json['content'] as String? ?? '',
        voiceUrl: json['voiceUrl'] as String?,
        transcript: json['transcript'] as String?,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        author: EvidenceCommentAuthor.fromJson(
          (json['author'] as Map<String, dynamic>?) ?? const {},
        ),
      );
}

final evidenceCommentsListProvider = AsyncNotifierProvider.autoDispose
    .family<EvidenceCommentsNotifier, List<EvidenceComment>, EvidenceCommentsRequest>(
        EvidenceCommentsNotifier.new);

/// Texto obrigatório no backend mesmo com `voiceUrl`; valor fixo para áudio.
const kVoiceCommentPlaceholder = 'Mensagem de voz';

class EvidenceCommentsNotifier
    extends AutoDisposeFamilyAsyncNotifier<List<EvidenceComment>, EvidenceCommentsRequest> {
  late String _evidenceId;
  String? _projectId;

  String _commentsPath({
    required String evidenceId,
    String? projectId,
  }) {
    final project = projectId?.trim();
    if (project != null && project.isNotEmpty) {
      return ApiEndpoints.projectEvidenceComments(project, evidenceId);
    }
    return ApiEndpoints.phaseEvidenceComments(evidenceId);
  }

  String _commentByIdPath({
    required String commentId,
    String? projectId,
  }) {
    final project = projectId?.trim();
    if (project != null && project.isNotEmpty) {
      return ApiEndpoints.projectEvidenceCommentById(project, commentId);
    }
    return ApiEndpoints.phaseEvidenceCommentById(commentId);
  }

  Future<List<EvidenceComment>> _fetch(
    String evidenceId, {
    String? projectId,
  }) async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.get(
      _commentsPath(evidenceId: evidenceId, projectId: projectId),
    );
    final data = (res.data as List<dynamic>? ?? const []);
    return data
        .map((e) => EvidenceComment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<EvidenceComment>> build(EvidenceCommentsRequest request) async {
    _evidenceId = request.evidenceId;
    _projectId = request.projectId?.trim();
    return _fetch(request.evidenceId, projectId: request.projectId);
  }

  Future<void> addTextComment(String rawContent) async {
    final trimmed = rawContent.trim();
    if (trimmed.isEmpty) return;

    final profile = await ref.read(workerProfileProvider.future);
    final optimisticId = 'optimistic-${DateTime.now().millisecondsSinceEpoch}';
    final optimistic = EvidenceComment(
      id: optimisticId,
      evidenceId: _evidenceId,
      authorId: profile?.userId ?? '',
      content: trimmed,
      createdAt: DateTime.now(),
      author: EvidenceCommentAuthor(
        id: profile?.userId ?? '',
        name: (profile?.name?.isNotEmpty ?? false) ? profile!.name! : 'Voce',
        avatarUrl: profile?.avatarUrl,
      ),
    );

    final previous = state.valueOrNull ?? [];
    state = AsyncData([...previous, optimistic]);

    try {
      final repo = ref.read(evidenceLocalRepositoryProvider);
      await repo.enqueueAction(
        idPrefix: _evidenceId,
        actionType: EvidenceOutboxActionType.evidenceComment,
        entityId: _evidenceId,
        payload: {
          'content': trimmed,
          if (_projectId != null && _projectId!.isNotEmpty)
            'projectId': _projectId,
        },
      );
      ref.read(evidenceSyncServiceProvider).flushQueue();
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }

  /// Gravação já salva em arquivo local; faz upload ao Storage e POST com `voiceUrl`.
  Future<void> addVoiceComment(String localFilePath) async {
    final voiceUrl = await uploadCommentVoice(localFilePath);

    final profile = await ref.read(workerProfileProvider.future);
    final optimisticId = 'optimistic-${DateTime.now().millisecondsSinceEpoch}';
    final optimistic = EvidenceComment(
      id: optimisticId,
      evidenceId: _evidenceId,
      authorId: profile?.userId ?? '',
      content: kVoiceCommentPlaceholder,
      voiceUrl: voiceUrl,
      createdAt: DateTime.now(),
      author: EvidenceCommentAuthor(
        id: profile?.userId ?? '',
        name: (profile?.name?.isNotEmpty ?? false) ? profile!.name! : 'Voce',
        avatarUrl: profile?.avatarUrl,
      ),
    );

    final previous = state.valueOrNull ?? [];
    state = AsyncData([...previous, optimistic]);

    try {
      final repo = ref.read(evidenceLocalRepositoryProvider);
      await repo.enqueueAction(
        idPrefix: _evidenceId,
        actionType: EvidenceOutboxActionType.evidenceComment,
        entityId: _evidenceId,
        payload: {
          'content': kVoiceCommentPlaceholder,
          'voiceUrl': voiceUrl,
          if (_projectId != null && _projectId!.isNotEmpty)
            'projectId': _projectId,
        },
      );
      ref.read(evidenceSyncServiceProvider).flushQueue();
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> deleteComment(String commentId) async {
    if (commentId.startsWith('optimistic-')) {
      final previous = state.valueOrNull ?? [];
      state = AsyncData(previous.where((c) => c.id != commentId).toList());
      return;
    }

    final previous = state.valueOrNull ?? [];
    state = AsyncData(previous.where((c) => c.id != commentId).toList());

    try {
      final api = ref.read(apiClientProvider);
      await api.dio.delete(
        _commentByIdPath(commentId: commentId, projectId: _projectId),
      );
      final fresh = await _fetch(_evidenceId, projectId: _projectId);
      state = AsyncData(fresh);
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }
}
