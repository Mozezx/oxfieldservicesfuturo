import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../theme/app_colors.dart';
import 'ox_loading.dart';

/// Miniatura de vídeo (URL http/https) para grelhas; usa [VideoThumbnail] nativo.
class VideoEvidenceThumb extends StatefulWidget {
  const VideoEvidenceThumb({
    super.key,
    required this.videoUrl,
    this.width = 96,
    this.height = 96,
    this.borderRadius = 12,
  });

  final String videoUrl;
  final double width;
  final double height;
  final double borderRadius;

  @override
  State<VideoEvidenceThumb> createState() => _VideoEvidenceThumbState();
}

class _VideoEvidenceThumbState extends State<VideoEvidenceThumb> {
  late Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadThumb();
  }

  @override
  void didUpdateWidget(covariant VideoEvidenceThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _future = _loadThumb();
    }
  }

  Future<Uint8List?> _loadThumb() {
    final url = widget.videoUrl.trim();
    if (url.isEmpty) return Future.value(null);
    return VideoThumbnail.thumbnailData(
      video: url,
      imageFormat: ImageFormat.JPEG,
      maxWidth: 400,
      quality: 75,
    ).catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: FutureBuilder<Uint8List?>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return OxShimmerBox(
              width: widget.width,
              height: widget.height,
              borderRadius: widget.borderRadius,
            );
          }
          final bytes = snap.data;
          if (bytes == null || bytes.isEmpty) {
            return _fallback();
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(bytes, fit: BoxFit.cover),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(widget.borderRadius),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                ),
                const Center(
                  child: Icon(
                    LucideIcons.playCircle,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _fallback() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        width: widget.width,
        height: widget.height,
        color: AppColors.surface2,
        alignment: Alignment.center,
        child: const Icon(
          LucideIcons.playCircle,
          color: AppColors.textSecondary,
          size: 36,
        ),
      ),
    );
  }
}
