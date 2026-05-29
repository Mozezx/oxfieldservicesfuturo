import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import 'ox_loading.dart';

/// Reprodutor de vídeo de rede com tap-para-reproduzir.
/// Exibe thumbnail (ou fallback escuro) até o toque; depois reproduz inline.
class VideoNetworkPlayer extends StatefulWidget {
  const VideoNetworkPlayer({
    super.key,
    required this.videoUrl,
    this.height = 220,
    this.borderRadius = 12,
  });

  final String videoUrl;
  final double height;
  final double borderRadius;

  @override
  State<VideoNetworkPlayer> createState() => _VideoNetworkPlayerState();
}

class _VideoNetworkPlayerState extends State<VideoNetworkPlayer> {
  late Future<Uint8List?> _thumbFuture;
  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _playing = false;
  bool _buffering = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _thumbFuture = _loadThumb();
  }

  Future<Uint8List?> _loadThumb() {
    final url = widget.videoUrl.trim();
    if (url.isEmpty) return Future.value(null);
    return VideoThumbnail.thumbnailData(
      video: url,
      imageFormat: ImageFormat.JPEG,
      maxWidth: 600,
      quality: 80,
    ).catchError((_) => null);
  }

  void _onVideoListener() {
    if (!mounted) return;
    final v = _ctrl!.value;
    setState(() {
      _playing = v.isPlaying;
      _buffering = v.isBuffering;
    });
  }

  Future<void> _togglePlay() async {
    if (_error) return;

    if (!_initialized) {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      try {
        await ctrl.initialize();
        ctrl.addListener(_onVideoListener);
        ctrl.setLooping(false);
        await ctrl.play();
        if (!mounted) {
          await ctrl.dispose();
          return;
        }
        setState(() {
          _ctrl = ctrl;
          _initialized = true;
          _playing = true;
        });
      } catch (_) {
        await ctrl.dispose();
        if (mounted) setState(() => _error = true);
      }
      return;
    }

    if (_ctrl!.value.isPlaying) {
      await _ctrl!.pause();
    } else {
      // replay from start if ended
      final pos = _ctrl!.value.position;
      final dur = _ctrl!.value.duration;
      if (dur > Duration.zero && pos >= dur) {
        await _ctrl!.seekTo(Duration.zero);
      }
      await _ctrl!.play();
    }
  }

  @override
  void dispose() {
    _ctrl?.removeListener(_onVideoListener);
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return SizedBox(
            width: w,
            height: widget.height,
            child: GestureDetector(
              onTap: _togglePlay,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Vídeo ou thumbnail
                  if (_initialized && _ctrl != null)
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _ctrl!.value.size.width,
                        height: _ctrl!.value.size.height,
                        child: VideoPlayer(_ctrl!),
                      ),
                    )
                  else
                    _ThumbnailLayer(
                      future: _thumbFuture,
                      width: w,
                      height: widget.height,
                    ),

                  // Overlay semi-transparente quando parado ou com buffer
                  if (!_playing || _buffering)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0x55000000),
                      ),
                    ),

                  // Ícone central
                  if (_error)
                    const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.alertCircle,
                              color: Colors.white70, size: 40),
                          SizedBox(height: 6),
                          Text(
                            'Erro ao carregar vídeo',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_buffering)
                    const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  else if (!_playing)
                    const Center(
                      child: Icon(
                        LucideIcons.playCircle,
                        color: Colors.white,
                        size: 52,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),

                  // Barra de progresso (quando tocando/pausado após início)
                  if (_initialized && _ctrl != null)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: VideoProgressIndicator(
                        _ctrl!,
                        allowScrubbing: true,
                        padding: EdgeInsets.zero,
                        colors: const VideoProgressColors(
                          playedColor: Color(0xFF14B8C8),
                          bufferedColor: Colors.white38,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ThumbnailLayer extends StatelessWidget {
  const _ThumbnailLayer({
    required this.future,
    required this.width,
    required this.height,
  });

  final Future<Uint8List?> future;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return OxShimmerBox(
            width: width,
            height: height,
            borderRadius: 0,
          );
        }
        final bytes = snap.data;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(bytes, fit: BoxFit.cover, width: width,
              height: height);
        }
        return Container(
          color: const Color(0xFF1C3A44),
          child: const Center(
            child: Icon(
              LucideIcons.film,
              color: Color(0xFF4FB0C0),
              size: 44,
            ),
          ),
        );
      },
    );
  }
}
