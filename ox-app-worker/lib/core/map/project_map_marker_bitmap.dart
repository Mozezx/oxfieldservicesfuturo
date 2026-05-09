import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../theme/app_colors.dart';

/// Pill-shaped label + dot pin (anchor bottom-center of image).
Future<BitmapDescriptor> buildProjectLabelMarker({
  required String title,
  required double devicePixelRatio,
}) async {
  final bytes = await _pillPngBytes(
    title: title,
    devicePixelRatio: devicePixelRatio,
  );
  return BitmapDescriptor.bytes(
    bytes,
    imagePixelRatio: devicePixelRatio,
  );
}

Future<Uint8List> _pillPngBytes({
  required String title,
  required double devicePixelRatio,
}) async {
  final scale = devicePixelRatio.clamp(2.0, 4.0);
  final paddingH = 12.0 * scale;
  final paddingV = 8.0 * scale;
  final dotR = 5.0 * scale;
  final gap = 4.0 * scale;
  final maxLabelW = 168.0 * scale;

  final tp = TextPainter(
    text: TextSpan(
      text: title,
      style: TextStyle(
        color: Colors.white,
        fontSize: 13 * scale,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
      ),
    ),
    maxLines: 2,
    ellipsis: '…',
    textDirection: TextDirection.ltr,
  );
  tp.layout(maxWidth: maxLabelW);

  final bubbleW = (tp.width + paddingH * 2).clamp(72.0 * scale, 200.0 * scale);
  final bubbleH = tp.height + paddingV * 2;
  final totalW = bubbleW;
  final totalH = bubbleH + gap + 2 * dotR;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final rrect = RRect.fromRectAndRadius(
    Rect.fromLTWH(0, 0, bubbleW, bubbleH),
    Radius.circular(12 * scale),
  );
  canvas.drawRRect(rrect, Paint()..color = AppColors.primary);

  tp.paint(canvas, Offset(paddingH, paddingV));

  final dotCx = totalW / 2;
  final dotCy = bubbleH + gap + dotR;
  canvas.drawCircle(
    Offset(dotCx, dotCy),
    dotR,
    Paint()..color = AppColors.info,
  );

  final picture = recorder.endRecording();
  final img = await picture.toImage(totalW.ceil(), totalH.ceil());
  final bd = await img.toByteData(format: ui.ImageByteFormat.png);
  return bd!.buffer.asUint8List();
}
