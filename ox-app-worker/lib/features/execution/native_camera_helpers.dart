import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'native_camera_capture_screen.dart';

/// Abre a captura integrada ao app worker (`camera` package), não o app de câmera do sistema.
Future<XFile?> openNativeCameraPhoto(BuildContext context) async {
  final captured = await Navigator.of(context).push<NativeCameraCaptureResult>(
    MaterialPageRoute<NativeCameraCaptureResult>(
      fullscreenDialog: true,
      builder: (_) => const NativeCameraCaptureScreen(
        initialMode: NativeCameraMode.photo,
        availableModes: {NativeCameraMode.photo},
      ),
    ),
  );
  if (captured == null) return null;
  return XFile(captured.path);
}

/// Grava vídeo com a mesma UI nativa do worker.
Future<XFile?> openNativeCameraVideo(BuildContext context) async {
  final captured = await Navigator.of(context).push<NativeCameraCaptureResult>(
    MaterialPageRoute<NativeCameraCaptureResult>(
      fullscreenDialog: true,
      builder: (_) => const NativeCameraCaptureScreen(
        initialMode: NativeCameraMode.video,
        availableModes: {NativeCameraMode.video},
      ),
    ),
  );
  if (captured == null) return null;
  return XFile(captured.path);
}
