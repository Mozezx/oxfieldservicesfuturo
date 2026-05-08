import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../auth/auth_me_provider.dart';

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
            : 'Usuário',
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

class EvidenceCommentsParams {
  const EvidenceCommentsParams({
    required this.evidenceId,
    this.projectId,
  });

  final String evidenceId;
  final String? projectId;
}

final evidenceCommentsListProvider = AsyncNotifierProvider.autoDispose.family<
    EvidenceCommentsNotifier, List<EvidenceComment>, EvidenceCommentsParams>(
  EvidenceCommentsNotifier.new,
);

class EvidenceCommentsNotifier
    extends AutoDisposeFamilyAsyncNotifier<List<EvidenceComment>, EvidenceCommentsParams> {
  late String _evidenceId;
  String? _projectId;

  bool get _isProjectEvidence {
    return _projectId != null && _projectId!.isNotEmpty;
  }

  Future<List<EvidenceComment>> _fetch(String evidenceId) async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.get(
      _isProjectEvidence
          ? ApiEndpoints.projectEvidenceComments(_projectId!, evidenceId)
          : ApiEndpoints.phaseEvidenceComments(evidenceId),
    );
    final data = (res.data as List<dynamic>? ?? const []);
    return data
        .map((e) => EvidenceComment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<EvidenceComment>> build(EvidenceCommentsParams params) async {
    _evidenceId = params.evidenceId;
    _projectId = params.projectId;
    return _fetch(_evidenceId);
  }

  Future<void> addTextComment(String rawContent) async {
    final trimmed = rawContent.trim();
    if (trimmed.isEmpty) return;

    final me = await ref.read(authMeProvider.future);
    final optimisticId = 'optimistic-${DateTime.now().millisecondsSinceEpoch}';
    final optimistic = EvidenceComment(
      id: optimisticId,
      evidenceId: _evidenceId,
      authorId: me?.id ?? '',
      content: trimmed,
      createdAt: DateTime.now(),
      author: EvidenceCommentAuthor(
        id: me?.id ?? '',
        name: (me?.name.isNotEmpty ?? false) ? me!.name : 'Você',
        avatarUrl: me?.avatarUrl,
      ),
    );

    final previous = state.valueOrNull ?? [];
    state = AsyncData([...previous, optimistic]);

    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.post<Map<String, dynamic>>(
        _isProjectEvidence
            ? ApiEndpoints.projectEvidenceComments(_projectId!, _evidenceId)
            : ApiEndpoints.phaseEvidenceComments(_evidenceId),
        data: {'content': trimmed},
      );
      final created = EvidenceComment.fromJson(res.data!);
      final withoutOpt = previous.where((c) => c.id != optimisticId).toList();
      state = AsyncData([...withoutOpt, created]);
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
        _isProjectEvidence
            ? ApiEndpoints.projectEvidenceCommentById(_projectId!, commentId)
            : ApiEndpoints.phaseEvidenceCommentById(commentId),
      );
      final fresh = await _fetch(_evidenceId);
      state = AsyncData(fresh);
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }
}
