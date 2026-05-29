import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/video_network_player.dart';
import '../../core/widgets/ox_cached_network_image.dart';
import '../../core/api/api_client.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_button.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_provider.dart';
import 'evidence_comments_provider.dart';
import 'execution_provider.dart';
import 'voice_comment_sheet.dart';

class EvidenceCommentsScreen extends ConsumerStatefulWidget {
  const EvidenceCommentsScreen({
    super.key,
    required this.evidence,
    this.projectId,
  });

  final EvidenceModel evidence;
  final String? projectId;

  @override
  ConsumerState<EvidenceCommentsScreen> createState() =>
      _EvidenceCommentsScreenState();
}

class _EvidenceCommentsScreenState
    extends ConsumerState<EvidenceCommentsScreen> {
  static final Map<String, String?> _addressCache = <String, String?>{};
  final TextEditingController _commentController = TextEditingController();
  bool _posting = false;
  bool _voicePosting = false;
  bool _captionLoading = false;
  String? _caption;
  Future<String?>? _addressFuture;
  late final EvidenceCommentsRequest _commentsRequest;

  @override
  void initState() {
    super.initState();
    _caption = widget.evidence.aiCaption;
    _commentsRequest = EvidenceCommentsRequest(
      evidenceId: widget.evidence.id,
      projectId: widget.projectId,
    );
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
      await ref
          .read(evidenceCommentsListProvider(_commentsRequest).notifier)
          .addTextComment(text);
      if (!mounted) return;
      _commentController.clear();
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.evidenceCommentsSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _sendVoiceComment() async {
    if (_voicePosting) return;
    final path = await showVoiceCommentSheet(context);
    if (path == null || path.isEmpty) return;
    setState(() => _voicePosting = true);
    try {
      await ref
          .read(evidenceCommentsListProvider(_commentsRequest).notifier)
          .addVoiceComment(path);
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.evidenceCommentsSendAudioError)),
        );
      }
    } finally {
      if (mounted) setState(() => _voicePosting = false);
    }
  }

  Future<void> _deleteComment(String commentId) async {
    try {
      await ref
          .read(evidenceCommentsListProvider(_commentsRequest).notifier)
          .deleteComment(commentId);
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.evidenceCommentsDeleteError)),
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

  Future<void> _generateCaption() async {
    if (_captionLoading || widget.evidence.isVideo) return;
    setState(() => _captionLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.post(
        ApiEndpoints.phaseEvidenceAiCaption(widget.evidence.id),
      );
      if (!mounted) return;
      setState(() =>
          _caption = (res.data as Map<String, dynamic>)['caption'] as String?);
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.evidenceAiCaptionGenerateError)),
        );
      }
    } finally {
      if (mounted) setState(() => _captionLoading = false);
    }
  }

  Future<void> _editCaption() async {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: _caption ?? '');
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.evidenceAiCaptionEditTitle),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: t.evidenceAiCaptionEditHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(t.commonCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(t.commonConfirm),
          ),
        ],
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _caption = updated.isEmpty ? null : updated);
  }

  String _formatRelative(DateTime date) {
    final t = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return t.evidenceCommentsNow;
    if (diff.inMinutes < 60) return t.evidenceCommentsMinutesAgo(diff.inMinutes);
    if (diff.inHours < 24) return t.evidenceCommentsHoursAgo(diff.inHours);
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  Future<String?> _resolveAddress(double latitude, double longitude) async {
    final cacheKey = '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';
    if (_addressCache.containsKey(cacheKey)) {
      return _addressCache[cacheKey];
    }
    try {
      final response = await Dio(
        BaseOptions(
          headers: const {'User-Agent': 'ox-field-services-worker/1.0'},
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      ).get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude.toStringAsFixed(7),
          'lon': longitude.toStringAsFixed(7),
          'accept-language': 'pt-BR,pt,en',
        },
      );
      final address = response.data?['display_name']?.toString().trim();
      final out = (address != null && address.isNotEmpty) ? address : null;
      _addressCache[cacheKey] = out;
      return out;
    } catch (_) {
      _addressCache[cacheKey] = null;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final commentsAsync =
        ref.watch(evidenceCommentsListProvider(_commentsRequest));
    final profileAsync = ref.watch(workerProfileProvider);
    final myUserId = profileAsync.valueOrNull?.userId;

    return Scaffold(
      appBar: OxAppBar(title: t.evidenceCommentsTitle),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async =>
            ref.invalidate(evidenceCommentsListProvider(_commentsRequest)),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      return widget.evidence.isVideo
                          ? VideoNetworkPlayer(
                              videoUrl: ApiEndpoints.resolvePublicMediaUrl(
                                widget.evidence.url,
                              ),
                              height: 220,
                              borderRadius: 12,
                            )
                          : OxCachedNetworkImage(
                              imageUrl: ApiEndpoints.resolvePublicMediaUrl(
                                widget.evidence.url,
                              ),
                              width: w,
                              height: 220,
                              fit: BoxFit.cover,
                              placeholderBorderRadius: 12,
                              errorWidget: (_, __, ___) => const Icon(
                                LucideIcons.image,
                                color: AppColors.textSecondary,
                              ),
                            );
                    },
                  ),
                ),
              ),
              if (widget.evidence.hasGps) ...[
                const SizedBox(height: 12),
                Row(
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
                          final address = snapshot.data;
                          if (snapshot.connectionState != ConnectionState.done) {
                            return const Text(
                              'Buscando endereço...',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontFamily: 'Inter',
                              ),
                            );
                          }
                          if (address == null || address.isEmpty) {
                            return Text(
                              coords,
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
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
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
              ],
              if (!widget.evidence.isVideo) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.evidenceAiCaptionTitle,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (_captionLoading) ...[
                        const LinearProgressIndicator(color: AppColors.accent),
                        const SizedBox(height: 8),
                        Text(
                          t.evidenceAiCaptionLoading,
                          style: TextStyle(
                            color: AppColors.textDisabled,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ] else if ((_caption ?? '').isNotEmpty) ...[
                        Text(
                          _caption!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontFamily: 'Inter',
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            onPressed: _editCaption,
                            icon: const Icon(LucideIcons.edit2, size: 16),
                          ),
                        ),
                      ] else ...[
                        Text(
                          t.evidenceAiCaptionUnavailable,
                          style: TextStyle(color: AppColors.textDisabled),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _generateCaption,
                          icon: const Icon(LucideIcons.sparkles, size: 16),
                          label: Text(t.evidenceAiCaptionGenerate),
                        ),
                      ],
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
                    t.evidenceCommentsLoadError('$e'),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (comments) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.evidenceCommentsCount(comments.length),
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
                          child: Text(
                            t.evidenceCommentsEmpty,
                            style: const TextStyle(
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
                                        title: Text(t.evidenceCommentsDeleteAction),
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
                                                    t.evidenceCommentsListenAudio,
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
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: t.evidenceCommentsInputHint,
                        hintStyle: const TextStyle(color: AppColors.textTertiary),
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
                  IconButton(
                    onPressed:
                        (_posting || _voicePosting) ? null : _sendVoiceComment,
                    icon: _voicePosting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          )
                        : const Icon(
                            LucideIcons.mic,
                            color: AppColors.accent,
                          ),
                  ),
                  SizedBox(
                    width: 106,
                    child: OxButton(
                      label: t.dialogSend,
                      fullWidth: false,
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
