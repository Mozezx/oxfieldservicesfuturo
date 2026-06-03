import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';

/// Resultado do modo feedback: print composto (página + desenho) + desenho só.
class FeedbackDraft {
  FeedbackDraft({this.screenshot, this.annotation, required this.pageUrl});

  final Uint8List? screenshot;
  final Uint8List? annotation;
  final String pageUrl;
}

/// Rótulos localizados do overlay de feedback.
class FeedbackOverlayLabels {
  const FeedbackOverlayLabels({
    required this.drawHint,
    required this.undo,
    required this.clear,
    required this.cancel,
    required this.done,
  });

  final String drawHint;
  final String undo;
  final String clear;
  final String cancel;
  final String done;
}

/// Overlay do modo feedback: desenhar à mão por cima do ecrã e capturar um print
/// da página (via RepaintBoundary) composto com o desenho num único PNG.
class FeedbackOverlay extends StatefulWidget {
  const FeedbackOverlay({
    super.key,
    required this.pageBoundaryKey,
    required this.pageUrl,
    required this.labels,
    required this.onCancel,
    required this.onComplete,
  });

  final GlobalKey pageBoundaryKey;
  final String pageUrl;
  final FeedbackOverlayLabels labels;
  final VoidCallback onCancel;
  final ValueChanged<FeedbackDraft> onComplete;

  @override
  State<FeedbackOverlay> createState() => _FeedbackOverlayState();
}

class _FeedbackOverlayState extends State<FeedbackOverlay> {
  final List<List<Offset>> _strokes = [];
  bool _capturing = false;
  bool _showHint = true;
  double _pillDragOffset = 0;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  void _start(Offset p) {
    setState(() => _strokes.add([p]));
  }

  void _move(Offset p) {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.last.add(p));
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.removeLast());
  }

  void _clear() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.clear());
  }

  bool get _hasStrokes => _strokes.any((s) => s.isNotEmpty);

  Future<void> _done() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    final dpr = MediaQuery.of(context).devicePixelRatio;

    Uint8List? screenshot;
    Uint8List? annotation;
    ui.Image? pageImg;
    try {
      final boundary = widget.pageBoundaryKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        pageImg = await boundary.toImage(pixelRatio: dpr);
      }
    } catch (_) {
      pageImg = null;
    }

    try {
      if (pageImg != null) {
        screenshot = await _compose(pageImg, dpr, withBackground: true);
        if (_hasStrokes) {
          annotation = await _compose(pageImg, dpr, withBackground: false);
        }
      }
    } catch (_) {
      // Falha na captura → ainda assim deixa registar a nota (sem print).
      screenshot = null;
      annotation = null;
    } finally {
      pageImg?.dispose();
    }

    if (!mounted) return;
    widget.onComplete(FeedbackDraft(
      screenshot: screenshot,
      annotation: annotation,
      pageUrl: widget.pageUrl,
    ));
  }

  /// Desenha (opcionalmente) a página + os traços (escalados pelo dpr) num PNG.
  Future<Uint8List> _compose(
    ui.Image pageImg,
    double dpr, {
    required bool withBackground,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (withBackground) {
      canvas.drawImage(pageImg, Offset.zero, Paint());
    }
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3.5 * dpr
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in _strokes) {
      if (stroke.isEmpty) continue;
      final path = Path()
        ..moveTo(stroke.first.dx * dpr, stroke.first.dy * dpr);
      if (stroke.length == 1) {
        path.lineTo(stroke.first.dx * dpr + 0.1, stroke.first.dy * dpr + 0.1);
      } else {
        for (var i = 1; i < stroke.length; i++) {
          path.lineTo(stroke[i].dx * dpr, stroke[i].dy * dpr);
        }
      }
      canvas.drawPath(path, paint);
    }
    final img = await recorder
        .endRecording()
        .toImage(pageImg.width, pageImg.height);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return bytes!.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    return Opacity(
      opacity: _capturing ? 0 : 1, // esconde o overlay no instante do print
      child: Stack(
        children: [
          // Camada de desenho (capta gestos e pinta os traços).
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) => _start(d.localPosition),
              onPanUpdate: (d) => _move(d.localPosition),
              child: CustomPaint(
                painter: _StrokePainter(_strokes),
                child: Container(color: Colors.black.withValues(alpha: 0.04)),
              ),
            ),
          ),

          // Dica no topo — some após 2 s.
          Positioned(
            top: pad.top + 14,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showHint ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.pencil,
                            size: 14, color: Colors.white),
                        const SizedBox(width: 7),
                        Text(
                          widget.labels.drawHint,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Barra de ações no rodapé — arrastável verticalmente.
          Positioned(
            bottom: pad.bottom + 20 + _pillDragOffset,
            left: 16,
            right: 16,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (d) {
                final screenH = MediaQuery.of(context).size.height;
                setState(() {
                  _pillDragOffset =
                      (_pillDragOffset - d.delta.dy).clamp(0.0, screenH * 0.7);
                });
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 24,
                        offset: Offset(0, 8)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle indicator
                    Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: Colors.white30,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      children: [
                        _RoundIconBtn(
                          icon: LucideIcons.undo2,
                          enabled: _hasStrokes,
                          onTap: _undo,
                        ),
                        _RoundIconBtn(
                          icon: LucideIcons.eraser,
                          enabled: _hasStrokes,
                          onTap: _clear,
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: widget.onCancel,
                          child: Text(
                            widget.labels.cancel,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        FilledButton.icon(
                          onPressed: _done,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: const Icon(LucideIcons.check, size: 16),
                          label: Text(widget.labels.done),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  const _RoundIconBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, size: 18),
      color: Colors.white,
      disabledColor: Colors.white24,
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawPoints(ui.PointMode.points, stroke, paint);
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter old) => true;
}
