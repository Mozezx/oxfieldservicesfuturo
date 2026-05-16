import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'native_camera_capture_screen.dart';

/// Abre a captura integrada ao app worker (`camera` package), não o app de câmera do sistema.
/// Usa rootNavigator para cobrir o shell inteiro (inclusive a bottom navigation bar).
Future<XFile?> openNativeCameraPhoto(BuildContext context) async {
  final captured =
      await Navigator.of(context, rootNavigator: true)
          .push<List<NativeCameraCaptureResult>>(
    MaterialPageRoute<List<NativeCameraCaptureResult>>(
      fullscreenDialog: true,
      builder: (_) => const NativeCameraCaptureScreen(
        initialMode: NativeCameraMode.photo,
        availableModes: {NativeCameraMode.photo},
        allowMultiCapture: false,
      ),
    ),
  );
  if (captured == null || captured.isEmpty) return null;
  return XFile(captured.first.path);
}

/// Grava vídeo com a mesma UI nativa do worker.
Future<XFile?> openNativeCameraVideo(BuildContext context) async {
  final captured =
      await Navigator.of(context, rootNavigator: true)
          .push<List<NativeCameraCaptureResult>>(
    MaterialPageRoute<List<NativeCameraCaptureResult>>(
      fullscreenDialog: true,
      builder: (_) => const NativeCameraCaptureScreen(
        initialMode: NativeCameraMode.video,
        availableModes: {NativeCameraMode.video},
        allowMultiCapture: false,
      ),
    ),
  );
  if (captured == null || captured.isEmpty) return null;
  return XFile(captured.first.path);
}
