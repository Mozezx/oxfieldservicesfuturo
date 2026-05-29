import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:video_player/video_player.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'reviews_provider.dart';

class PhaseReviewScreen extends ConsumerStatefulWidget {
  const PhaseReviewScreen({super.key, required this.phaseId});

  final String phaseId;

  @override
  ConsumerState<PhaseReviewScreen> createState() => _PhaseReviewScreenState();
}

class _PhaseReviewScreenState extends ConsumerState<PhaseReviewScreen> {
  final _commentCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(String action) async {
    final t = AppLocalizations.of(context);

    if (action == 'reject' && _commentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.rejectCommentRequired),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final td = AppLocalizations.of(ctx);
        return AlertDialog(
          title: Text(
              action == 'approve' ? td.approvePhaseTitle : td.rejectPhaseTitle),
          content: Text(action == 'approve'
              ? td.approvePhaseConfirm
              : td.rejectPhaseConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(td.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    action == 'approve' ? AppColors.success : AppColors.error,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action == 'approve' ? td.approve : td.reject),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.dio.post(
        ApiEndpoints.inspectorReviewPhase(widget.phaseId),
        data: {
          'action': action,
          if (_commentCtrl.text.trim().isNotEmpty)
            'comment': _commentCtrl.text.trim(),
        },
      );

      ref.invalidate(pendingReviewsProvider);

      if (mounted) {
        final t2 = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(action == 'approve'
                ? t2.approvedSuccess
                : t2.rejectedSuccess),
            backgroundColor:
                action == 'approve' ? AppColors.success : AppColors.warning,
          ),
        );
        context.go('/reviews');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.of(context).errorGeneric}\n${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phaseAsync = ref.watch(phaseReviewDetailProvider(widget.phaseId));

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).reviewScreenTitle),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.go('/reviews'),
        ),
      ),
      body: phaseAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (phase) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async =>
              ref.invalidate(phaseReviewDetailProvider(widget.phaseId)),
          child: _buildContent(phase),
        ),
      ),
    );
  }

  Widget _buildContent(PendingReviewPhase phase) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Cabeçalho ────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phase.project.title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fase ${phase.order}: ${phase.name}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
                if (phase.project.address != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(LucideIcons.mapPin,
                          size: 14, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          phase.project.address!,
                          style: const TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (phase.assignedWorker?.name != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(LucideIcons.hardHat,
                          size: 14, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text(
                        'Worker: ${phase.assignedWorker!.name}',
                        style: const TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 12,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Evidências ───────────────────────────────────────────────────
          _SectionTitle(
            icon: LucideIcons.camera,
            title: 'Evidências (${phase.evidences.length})',
          ),
          const SizedBox(height: 12),
          if (phase.evidences.isEmpty)
            const _EmptySection(label: 'Nenhuma evidência enviada')
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemCount: phase.evidences.length,
              itemBuilder: (_, i) {
                final ev = phase.evidences[i];
                final resolvedUrl =
                    ApiEndpoints.resolvePublicMediaUrl(ev.url);
                return GestureDetector(
                  onTap: () => _showFullscreen(resolvedUrl, ev.isVideo),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: ev.isVideo
                            ? Container(
                                color: AppColors.surface2,
                                child: const Icon(
                                  LucideIcons.playCircle,
                                  size: 36,
                                  color: AppColors.primary,
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: resolvedUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                    color: AppColors.surface2),
                                errorWidget: (_, __, ___) => Container(
                                  color: AppColors.surface2,
                                  child: const Icon(LucideIcons.image,
                                      color: AppColors.textDisabled),
                                ),
                              ),
                      ),
                      if (ev.latitude != null)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(LucideIcons.mapPin,
                                size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 20),

          // ── GPS ──────────────────────────────────────────────────────────
          if (phase.latitude != null && phase.longitude != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.locateFixed,
                      size: 16, color: AppColors.info),
                  const SizedBox(width: 8),
                  Text(
                    'GPS: ${phase.latitude!.toStringAsFixed(5)}, ${phase.longitude!.toStringAsFixed(5)}',
                    style: const TextStyle(
                      color: AppColors.info,
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── Comentário do inspetor ───────────────────────────────────────
          Builder(builder: (ctx) {
            final t = AppLocalizations.of(ctx);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  icon: LucideIcons.messageSquare,
                  title: t.inspectorCommentTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  t.commentNote,
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 11,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _commentCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: t.commentHint,
                    hintStyle:
                        const TextStyle(color: AppColors.textDisabled),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _submitting ? null : () => _submit('reject'),
                        icon: const Icon(LucideIcons.x, size: 18),
                        label: Text(t.reject),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          minimumSize: const Size.fromHeight(52),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            _submitting ? null : () => _submit('approve'),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(LucideIcons.check, size: 18),
                        label: Text(t.approve),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          minimumSize: const Size.fromHeight(52),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showFullscreen(String url, bool isVideo) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _MediaFullscreenDialog(url: url, isVideo: isVideo),
    );
  }
}

class _MediaFullscreenDialog extends StatefulWidget {
  const _MediaFullscreenDialog({required this.url, required this.isVideo});

  final String url;
  final bool isVideo;

  @override
  State<_MediaFullscreenDialog> createState() => _MediaFullscreenDialogState();
}

class _MediaFullscreenDialogState extends State<_MediaFullscreenDialog> {
  VideoPlayerController? _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
        ..initialize().then((_) {
          if (mounted) {
            setState(() => _initialized = true);
            _controller!.play();
          }
        });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Center(
            child: widget.isVideo ? _buildVideo() : _buildImage(),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black45,
                  ),
                  icon: const Icon(LucideIcons.x, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    return InteractiveViewer(
      child: CachedNetworkImage(
        imageUrl: widget.url,
        fit: BoxFit.contain,
        placeholder: (_, __) =>
            const CircularProgressIndicator(color: Colors.white),
        errorWidget: (_, __, ___) =>
            const Icon(LucideIcons.imageOff, size: 64, color: Colors.white54),
      ),
    );
  }

  Widget _buildVideo() {
    if (!_initialized || _controller == null) {
      return const CircularProgressIndicator(color: Colors.white);
    }
    return GestureDetector(
      onTap: () => setState(() {
        _controller!.value.isPlaying
            ? _controller!.pause()
            : _controller!.play();
      }),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _controller!.value.aspectRatio,
            child: VideoPlayer(_controller!),
          ),
          if (!_controller!.value.isPlaying)
            const Icon(LucideIcons.playCircle,
                size: 64, color: Colors.white70),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontFamily: 'Inter',
          ),
        ),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textTertiary,
          fontSize: 13,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}
