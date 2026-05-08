import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:video_player/video_player.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import 'phase_provider.dart';

/// Miniatura na galeria: imagem via rede; vídeo tenta renderizar o primeiro frame.
class EvidenceThumbnail extends StatelessWidget {
  const EvidenceThumbnail({
    super.key,
    required this.evidence,
    this.fit = BoxFit.cover,
  });

  final EvidenceModel evidence;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (evidence.url.trim().isEmpty) {
      return Container(
        color: AppColors.surface2,
        child: const Center(
          child: Icon(LucideIcons.image, color: AppColors.textSecondary),
        ),
      );
    }

    if (evidence.isVideo) {
      return _VideoEvidenceThumbnail(
        url: ApiEndpoints.resolvePublicMediaUrl(evidence.url),
        fit: fit,
      );
    }

    return CachedNetworkImage(
      imageUrl: ApiEndpoints.resolvePublicMediaUrl(evidence.url),
      fit: fit,
      placeholder: (_, __) => Container(
        color: AppColors.surface2,
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accent,
            ),
          ),
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        color: AppColors.surface2,
        child: const Icon(LucideIcons.image, color: AppColors.textSecondary),
      ),
    );
  }
}

class _VideoEvidenceThumbnail extends StatefulWidget {
  const _VideoEvidenceThumbnail({required this.url, required this.fit});

  final String url;
  final BoxFit fit;

  @override
  State<_VideoEvidenceThumbnail> createState() => _VideoEvidenceThumbnailState();
}

class _VideoEvidenceThumbnailState extends State<_VideoEvidenceThumbnail> {
  VideoPlayerController? _controller;
  Future<void>? _init;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _init = _controller!.initialize().then((_) {
      _controller!.pause();
      if (mounted) setState(() {});
    }).catchError((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || _init == null) {
      return _videoFallback();
    }

    return FutureBuilder<void>(
      future: _init,
      builder: (context, snapshot) {
        final initialized = controller.value.isInitialized;
        if (!initialized) {
          return _videoFallback(
            loading: snapshot.connectionState != ConnectionState.done,
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: widget.fit,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
            Container(color: Colors.black26),
            const Center(
              child: Icon(
                LucideIcons.play,
                color: Colors.white,
                size: 34,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _videoFallback({bool loading = false}) {
    return ColoredBox(
      color: AppColors.surface2,
      child: Center(
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              )
            : Icon(
                LucideIcons.play,
                color: AppColors.textSecondary.withValues(alpha: 0.9),
                size: 36,
              ),
      ),
    );
  }
}

void showEvidenceViewer(BuildContext context, EvidenceModel evidence) {
  if (evidence.isVideo) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _VideoEvidenceDialog(
        url: ApiEndpoints.resolvePublicMediaUrl(evidence.url),
      ),
    );
    return;
  }

  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: EdgeInsets.zero,
      child: SizedBox.expand(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: CachedNetworkImage(
                  imageUrl: ApiEndpoints.resolvePublicMediaUrl(evidence.url),
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                  errorWidget: (_, __, ___) => const Icon(
                    LucideIcons.image,
                    color: Colors.white54,
                    size: 48,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: const Icon(LucideIcons.x, color: Colors.white),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _VideoEvidenceDialog extends StatefulWidget {
  const _VideoEvidenceDialog({required this.url});

  final String url;

  @override
  State<_VideoEvidenceDialog> createState() => _VideoEvidenceDialogState();
}

class _VideoEvidenceDialogState extends State<_VideoEvidenceDialog> {
  late final VideoPlayerController _controller;
  late final Future<void> _init;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _init = _controller.initialize().then((_) {
      if (mounted) setState(() {});
    }).catchError((_) {
      if (mounted) setState(() {});
    });
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: FutureBuilder<void>(
        future: _init,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(
              width: 200,
              height: 160,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            );
          }
          if (!_controller.value.isInitialized) {
            final err = _controller.value.errorDescription;
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                err != null && err.isNotEmpty
                    ? 'Não foi possível abrir o vídeo: $err'
                    : 'Não foi possível abrir o vídeo.',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final maxHeight = constraints.maxHeight > 0
                  ? constraints.maxHeight * 0.9
                  : MediaQuery.of(context).size.height * 0.9;

              return ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(LucideIcons.x, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Flexible(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: _controller.value.aspectRatio,
                          child: VideoPlayer(_controller),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 12),
                      child: IconButton(
                        iconSize: 40,
                        color: Colors.white,
                        icon: Icon(
                          _controller.value.isPlaying
                              ? LucideIcons.pause
                              : LucideIcons.play,
                        ),
                        onPressed: () {
                          if (_controller.value.isPlaying) {
                            _controller.pause();
                          } else {
                            _controller.play();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
