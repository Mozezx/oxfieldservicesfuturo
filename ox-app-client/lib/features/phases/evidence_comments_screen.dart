import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_button.dart';
import '../auth/auth_me_provider.dart';
import 'evidence_comments_provider.dart';
import 'evidence_media.dart';
import 'phase_provider.dart';

class EvidenceCommentsScreen extends ConsumerStatefulWidget {
  const EvidenceCommentsScreen({
    super.key,
    required this.evidence,
  });

  final EvidenceModel evidence;

  @override
  ConsumerState<EvidenceCommentsScreen> createState() =>
      _EvidenceCommentsScreenState();
}

class _EvidenceCommentsScreenState
    extends ConsumerState<EvidenceCommentsScreen> {
  static final Map<String, String?> _addressCache = <String, String?>{};
  final TextEditingController _commentController = TextEditingController();
  bool _posting = false;
  Future<String?>? _addressFuture;

  EvidenceCommentsParams get _commentsParams => EvidenceCommentsParams(
        evidenceId: widget.evidence.id,
        projectId: widget.evidence.projectId,
      );

  @override
  void initState() {
    super.initState();
    if (widget.evidence.hasGps) {
      _addressFuture = _resolveAddress(
        widget.evidence.latitude!,
        widget.evidence.longitude!,
      );
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _posting) return;
    setState(() => _posting = true);
    try {
      await ref.read(evidenceCommentsListProvider(_commentsParams).notifier).addTextComment(text);
      if (!mounted) return;
      _commentController.clear();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar o comentário.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _deleteComment(String commentId) async {
    try {
      await ref.read(evidenceCommentsListProvider(_commentsParams).notifier).deleteComment(commentId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível excluir o comentário.'),
          ),
        );
      }
    }
  }

  Future<void> _openVoiceUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _formatRelative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'agora';
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'há ${diff.inHours} h';
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  Future<String?> _resolveAddress(double latitude, double longitude) async {
    final cacheKey = '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';
    final cached = _addressCache[cacheKey];
    if (cached != null) return cached;
    try {
      final dio = Dio(
        BaseOptions(
          headers: const {
            'User-Agent': 'ox-field-services-client/1.0',
          },
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final response = await dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude.toStringAsFixed(7),
          'lon': longitude.toStringAsFixed(7),
          'accept-language': 'pt-BR,pt,en',
        },
      );
      final data = response.data ?? const <String, dynamic>{};
      final displayName = data['display_name']?.toString().trim();
      final result = (displayName != null && displayName.isNotEmpty)
          ? displayName
          : null;
      _addressCache[cacheKey] = result;
      return result;
    } catch (_) {
      _addressCache[cacheKey] = null;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(evidenceCommentsListProvider(_commentsParams));
    final meAsync = ref.watch(authMeProvider);
    final myUserId = meAsync.valueOrNull?.id;

    return Scaffold(
      appBar: const OxAppBar(title: 'Evidência'),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async => ref.invalidate(evidenceCommentsListProvider(_commentsParams)),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => showEvidenceViewer(context, widget.evidence),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: EvidenceThumbnail(evidence: widget.evidence),
                  ),
                ),
              ),
              if (widget.evidence.hasGps) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 18,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: FutureBuilder<String?>(
                          future: _addressFuture,
                          builder: (context, snapshot) {
                            final coords =
                                '${widget.evidence.latitude!.toStringAsFixed(5)}, '
                                '${widget.evidence.longitude!.toStringAsFixed(5)}';
                            if (snapshot.connectionState != ConnectionState.done) {
                              return const Text(
                                'Buscando endereço da evidência...',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontFamily: 'Inter',
                                ),
                              );
                            }
                            final address = snapshot.data;
                            if (address == null || address.isEmpty) {
                              return Text(
                                'Localização: $coords',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontFamily: 'Inter',
                                ),
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  address,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  coords,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              commentsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: 32),
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Erro ao carregar comentários: $e',
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (comments) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Comentários (${comments.length})',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (comments.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: const Text(
                            'Nenhum comentário ainda.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                      ...comments.map((comment) {
                        final initial = comment.author.name.isNotEmpty
                            ? comment.author.name[0].toUpperCase()
                            : '?';
                        final canDelete = myUserId != null &&
                            (comment.authorId == myUserId ||
                                comment.author.id == myUserId);
                        return GestureDetector(
                          onLongPress: canDelete
                              ? () async {
                                  final shouldDelete =
                                      await showModalBottomSheet<bool>(
                                    context: context,
                                    builder: (ctx) => SafeArea(
                                      child: ListTile(
                                        leading: const Icon(
                                          LucideIcons.trash2,
                                          color: AppColors.error,
                                        ),
                                        title: const Text('Excluir comentário'),
                                        onTap: () => Navigator.pop(ctx, true),
                                      ),
                                    ),
                                  );
                                  if (shouldDelete == true) {
                                    await _deleteComment(comment.id);
                                  }
                                }
                              : null,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.surface2,
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        comment.author.name,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        comment.content,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                      if (comment.voiceUrl != null &&
                                          comment.voiceUrl!.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        InkWell(
                                          onTap: () =>
                                              _openVoiceUrl(comment.voiceUrl!),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                LucideIcons.mic,
                                                size: 16,
                                                color: AppColors.accent,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                comment.transcript ??
                                                    'Ouvir áudio',
                                                style: const TextStyle(
                                                  color: AppColors.accent,
                                                  fontWeight: FontWeight.w600,
                                                  fontFamily: 'Inter',
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 6),
                                      Text(
                                        _formatRelative(comment.createdAt),
                                        style: const TextStyle(
                                          color: AppColors.textDisabled,
                                          fontSize: 12,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Adicionar comentário...',
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.divider),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.divider),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 120,
                    child: OxButton(
                      label: 'Enviar',
                      icon: LucideIcons.send,
                      isLoading: _posting,
                      onPressed: _posting ? null : _sendComment,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
