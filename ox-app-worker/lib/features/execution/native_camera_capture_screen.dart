import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

enum NativeCameraMode {
  scan('SCAN'),
  walkthrough('WALKTHRU'),
  photo('PHOTO'),
  video('VIDEO');

  const NativeCameraMode(this.label);
  final String label;
}

class NativeCameraCaptureResult {
  const NativeCameraCaptureResult({
    required this.path,
    required this.mode,
    required this.isVideo,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    this.capturedAt,
  });

  final String path;
  final NativeCameraMode mode;
  final bool isVideo;

  /// Populated for photos when location permission is granted (not for videos).
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;
  final DateTime? capturedAt;
}

class NativeCameraCaptureScreen extends StatefulWidget {
  const NativeCameraCaptureScreen({
    super.key,
    this.initialMode = NativeCameraMode.photo,
    this.availableModes = const {
      NativeCameraMode.scan,
      NativeCameraMode.walkthrough,
      NativeCameraMode.photo,
      NativeCameraMode.video,
    },
    this.allowMultiCapture = true,
  });

  final NativeCameraMode initialMode;
  final Set<NativeCameraMode> availableModes;

  /// When false, first captured photo/video pops immediately with a single-item list (helpers).
  final bool allowMultiCapture;

  @override
  State<NativeCameraCaptureScreen> createState() =>
      _NativeCameraCaptureScreenState();
}

class _NativeCameraCaptureScreenState extends State<NativeCameraCaptureScreen> {
  final _picker = ImagePicker();
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _isLoading = true;
  bool _isCapturing = false;
  bool _isRecording = false;
  bool _flashEnabled = false;
  bool _showShutterFlash = false;
  bool _isShutterPressed = false;
  NativeCameraMode _selectedMode = NativeCameraMode.photo;
  Duration _recordingDuration = Duration.zero;
  DateTime? _recordingStartedAt;
  final List<NativeCameraCaptureResult> _items = [];
  String? _error;
  ValueNotifier<int>? _recordingTicker;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.availableModes.contains(widget.initialMode)
        ? widget.initialMode
        : NativeCameraMode.photo;
    _recordingTicker = ValueNotifier<int>(0);
    _initializeCamera();
  }

  Future<({double? lat, double? lon, double? acc, DateTime? at})?>
      _gpsForPhoto() async {
    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) return null;
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );
      final now = DateTime.now();
      return (
        lat: pos.latitude,
        lon: pos.longitude,
        acc: pos.accuracy,
        at: now,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _error = 'Nenhuma camera encontrada.';
          _isLoading = false;
        });
        return;
      }

      _cameras = cameras;
      _cameraIndex = cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
      if (_cameraIndex < 0) _cameraIndex = 0;
      await _startController(_cameras[_cameraIndex]);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Nao foi possivel abrir a camera.';
        _isLoading = false;
      });
    }
  }

  Future<void> _startController(CameraDescription camera) async {
    await _controller?.dispose();
    // Prefer a higher resolution for sharper photos/preview; fall back to a
    // lower preset if the device can't initialize at that resolution.
    for (final preset in const [
      ResolutionPreset.veryHigh,
      ResolutionPreset.high,
    ]) {
      final controller = CameraController(
        camera,
        preset,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      try {
        await controller.initialize();
        await controller.setFlashMode(FlashMode.off);
        if (!mounted) {
          await controller.dispose();
          return;
        }
        setState(() {
          _controller = controller;
          _isLoading = false;
          _error = null;
          _flashEnabled = false;
          _isRecording = false;
          _recordingDuration = Duration.zero;
        });
        return;
      } catch (_) {
        await controller.dispose();
        // Try the next (lower) preset before giving up.
      }
    }
    if (!mounted) return;
    setState(() {
      _error = 'Falha ao inicializar a camera.';
      _isLoading = false;
    });
  }

  Future<void> _toggleFlash() async {
    if (_controller == null) return;
    final next = !_flashEnabled;
    try {
      await _controller!.setFlashMode(next ? FlashMode.always : FlashMode.off);
      if (!mounted) return;
      setState(() => _flashEnabled = next);
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isCapturing || _isRecording) return;
    setState(() => _isLoading = true);
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startController(_cameras[_cameraIndex]);
  }

  bool get _modeIsVideo =>
      _selectedMode == NativeCameraMode.video ||
      _selectedMode == NativeCameraMode.walkthrough;

  bool get _immediatePop =>
      _selectedMode == NativeCameraMode.scan || !widget.allowMultiCapture;

  Future<void> _takePhoto() async {
    if (_controller == null ||
        _isCapturing ||
        !_controller!.value.isInitialized ||
        _modeIsVideo) {
      return;
    }
    setState(() {
      _isShutterPressed = true;
      _showShutterFlash = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 70));
    if (mounted) {
      setState(() {
        _isShutterPressed = false;
        _showShutterFlash = false;
      });
    }
    setState(() => _isCapturing = true);
    try {
      final picture = await _controller!.takePicture();
      if (!mounted) return;

      ({double? lat, double? lon, double? acc, DateTime? at})? gps;
      gps = await _gpsForPhoto();
      if (!mounted) return;

      final result = NativeCameraCaptureResult(
        path: picture.path,
        mode: _selectedMode,
        isVideo: false,
        latitude: gps?.lat,
        longitude: gps?.lon,
        gpsAccuracy: gps?.acc,
        capturedAt: gps?.at,
      );

      if (_immediatePop) {
        Navigator.of(context).pop(<NativeCameraCaptureResult>[result]);
        return;
      }

      setState(() => _items.add(result));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao capturar foto.')),
      );
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _startRecording() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isRecording ||
        _isCapturing ||
        !_modeIsVideo) {
      return;
    }
    try {
      await controller.startVideoRecording();
      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _recordingStartedAt = DateTime.now();
        _recordingDuration = Duration.zero;
      });
      _tickRecordingTimer();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao iniciar gravacao.')),
      );
    }
  }

  Future<void> _stopRecording() async {
    final controller = _controller;
    if (controller == null || !_isRecording) return;
    try {
      final file = await controller.stopVideoRecording();
      if (!mounted) return;
      final result = NativeCameraCaptureResult(
        path: file.path,
        mode: _selectedMode,
        isVideo: true,
      );
      if (_immediatePop) {
        Navigator.of(context).pop(<NativeCameraCaptureResult>[result]);
        return;
      }
      setState(() {
        _items.add(result);
        _isRecording = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isRecording = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao finalizar gravacao.')),
      );
    }
  }

  Future<void> _tickRecordingTimer() async {
    while (mounted && _isRecording) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted || !_isRecording) return;
      final started = _recordingStartedAt;
      if (started == null) return;
      setState(() => _recordingDuration = DateTime.now().difference(started));
      _recordingTicker?.value = _recordingDuration.inSeconds;
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isRecording) return;

    // Vídeo: o image_picker só importa um por vez.
    if (_modeIsVideo) {
      final file = await _picker.pickVideo(source: ImageSource.gallery);
      if (!mounted || file == null) return;
      Navigator.of(context).pop(<NativeCameraCaptureResult>[
        NativeCameraCaptureResult(
          path: file.path,
          mode: _selectedMode,
          isVideo: true,
        ),
      ]);
      return;
    }

    // Fotos: permite selecionar vários da galeria de uma vez quando o fluxo
    // aceita multi-captura; senão mantém seleção única.
    final List<XFile> files;
    if (widget.allowMultiCapture) {
      files = await _picker.pickMultiImage(imageQuality: 90, maxWidth: 2560);
    } else {
      final single = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 2560,
      );
      files = single == null ? const <XFile>[] : <XFile>[single];
    }
    if (!mounted || files.isEmpty) return;

    // GPS atual aplicado ao lote (mesma semântica do pick único anterior).
    final gps = await _gpsForPhoto();
    if (!mounted) return;

    final results = files
        .map(
          (file) => NativeCameraCaptureResult(
            path: file.path,
            mode: _selectedMode,
            isVideo: false,
            latitude: gps?.lat,
            longitude: gps?.lon,
            gpsAccuracy: gps?.acc,
            capturedAt: gps?.at,
          ),
        )
        .toList();
    Navigator.of(context).pop(results);
  }

  void _confirm() {
    if (_items.isEmpty || _isRecording) return;
    Navigator.of(context).pop(List<NativeCameraCaptureResult>.from(_items));
  }

  void _changeMode(NativeCameraMode mode) {
    if (_isRecording || !widget.availableModes.contains(mode)) return;
    setState(() => _selectedMode = mode);
  }

  Future<void> _onShutterTap() async {
    if (_modeIsVideo) {
      if (_isRecording) {
        await _stopRecording();
      } else {
        await _startRecording();
      }
      return;
    }
    await _takePhoto();
  }

  @override
  void dispose() {
    _recordingTicker?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            : _error != null
                ? _CameraErrorState(message: _error!)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      if (preview != null && preview.value.isInitialized)
                        CameraPreview(preview),
                      if (_showShutterFlash)
                        IgnorePointer(
                          child: Container(
                              color: Colors.white.withValues(alpha: 0.18)),
                        ),
                      _TopControlsOverlay(
                        flashEnabled: _flashEnabled,
                        isRecording: _isRecording,
                        recordingDuration: _recordingDuration,
                        onFlashTap: _toggleFlash,
                        onSwitchTap: _switchCamera,
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: _BottomBar(
                          capturedPath:
                              _items.isNotEmpty ? _items.last.path : null,
                          thumbIsVideo: _items.isNotEmpty
                              ? _items.last.isVideo
                              : _modeIsVideo,
                          captureCount: _items.length,
                          isCapturing: _isCapturing,
                          isRecording: _isRecording,
                          modeIsVideo: _modeIsVideo,
                          selectedMode: _selectedMode,
                          isShutterPressed: _isShutterPressed,
                          modeOptions: widget.availableModes.toList(),
                          onModeChanged: _changeMode,
                          onGalleryTap: _pickFromGallery,
                          onShutterTap: _onShutterTap,
                          onDoneTap: _confirm,
                          allowMultiCapture: widget.allowMultiCapture,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

/// Flash / flip / mic / settings fixos no canto superior direito (abaixo da status bar).
class _TopControlsOverlay extends StatelessWidget {
  const _TopControlsOverlay({
    required this.flashEnabled,
    required this.isRecording,
    required this.recordingDuration,
    required this.onFlashTap,
    required this.onSwitchTap,
  });

  final bool flashEnabled;
  final bool isRecording;
  final Duration recordingDuration;
  final VoidCallback onFlashTap;
  final VoidCallback onSwitchTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 6,
      left: 12,
      right: 12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isRecording)
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${recordingDuration.inMinutes.toString().padLeft(2, '0')}:${(recordingDuration.inSeconds % 60).toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _CircleIconButton(
                icon: flashEnabled ? LucideIcons.zap : LucideIcons.zapOff,
                onTap: onFlashTap,
              ),
              const SizedBox(width: 8),
              _CircleIconButton(
                icon: LucideIcons.refreshCcw,
                onTap: onSwitchTap,
              ),
              const SizedBox(width: 8),
              const _CircleIconButton(
                icon: LucideIcons.micOff,
              ),
              const SizedBox(width: 8),
              const _CircleIconButton(
                icon: LucideIcons.settings,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.capturedPath,
    required this.thumbIsVideo,
    required this.captureCount,
    required this.isCapturing,
    required this.isRecording,
    required this.modeIsVideo,
    required this.selectedMode,
    required this.isShutterPressed,
    required this.modeOptions,
    required this.onModeChanged,
    required this.onGalleryTap,
    required this.onShutterTap,
    required this.onDoneTap,
    required this.allowMultiCapture,
  });

  final String? capturedPath;

  /// Last captured media type (for thumbnail when batch is mixed photo+video).
  final bool thumbIsVideo;
  final int captureCount;
  final bool isCapturing;
  final bool isRecording;
  final bool modeIsVideo;
  final NativeCameraMode selectedMode;
  final bool isShutterPressed;
  final List<NativeCameraMode> modeOptions;
  final ValueChanged<NativeCameraMode> onModeChanged;
  final VoidCallback onGalleryTap;
  final VoidCallback onShutterTap;
  final VoidCallback onDoneTap;
  final bool allowMultiCapture;

  @override
  Widget build(BuildContext context) {
    final canDone = capturedPath != null && !isRecording;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.04),
            Colors.black.withValues(alpha: 0.58),
            Colors.black.withValues(alpha: 0.82),
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: onGalleryTap,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        color: Colors.white.withValues(alpha: 0.11),
                        child: capturedPath == null
                            ? Icon(
                                thumbIsVideo
                                    ? LucideIcons.video
                                    : LucideIcons.image,
                                color: Colors.white,
                                size: 20,
                              )
                            : Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned.fill(
                                    child: _GalleryThumb(
                                      path: capturedPath!,
                                      isVideo: thumbIsVideo,
                                    ),
                                  ),
                                  if (allowMultiCapture && captureCount > 1)
                                    Positioned(
                                      top: -4,
                                      right: -4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF4D8DFF),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '$captureCount',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: isCapturing ? null : onShutterTap,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 100),
                  scale: isShutterPressed ? 0.9 : 1,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3.5),
                    ),
                    child: Center(
                      child: Container(
                        width: selectedMode == NativeCameraMode.video ||
                                selectedMode == NativeCameraMode.walkthrough
                            ? 30
                            : 62,
                        height: selectedMode == NativeCameraMode.video ||
                                selectedMode == NativeCameraMode.walkthrough
                            ? 30
                            : 62,
                        decoration: BoxDecoration(
                          shape: selectedMode == NativeCameraMode.video ||
                                  selectedMode == NativeCameraMode.walkthrough
                              ? BoxShape.rectangle
                              : BoxShape.circle,
                          borderRadius: selectedMode ==
                                      NativeCameraMode.video ||
                                  selectedMode == NativeCameraMode.walkthrough
                              ? BorderRadius.circular(8)
                              : null,
                          color: modeIsVideo && isRecording
                              ? const Color(0xFFE53935)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (allowMultiCapture && captureCount > 1)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '$captureCount',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      TextButton(
                        onPressed: canDone ? onDoneTap : null,
                        style: TextButton.styleFrom(
                          foregroundColor:
                              canDone ? Colors.white : Colors.white38,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Done',
                          maxLines: 1,
                          overflow: TextOverflow.visible,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ModeSelector(
            selectedMode: selectedMode,
            modeOptions: modeOptions,
            onChanged: onModeChanged,
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom > 0 ? 2 : 10),
        ],
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({
    required this.selectedMode,
    required this.modeOptions,
    required this.onChanged,
  });

  final NativeCameraMode selectedMode;
  final List<NativeCameraMode> modeOptions;
  final ValueChanged<NativeCameraMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: modeOptions
            .map(
              (mode) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: GestureDetector(
                  onTap: () => onChanged(mode),
                  child: Text(
                    mode.label,
                    style: TextStyle(
                      color: selectedMode == mode
                          ? const Color(0xFF4D8DFF)
                          : Colors.white.withValues(alpha: 0.66),
                      fontWeight: selectedMode == mode
                          ? FontWeight.w700
                          : FontWeight.w500,
                      letterSpacing: 0.3,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _GalleryThumb extends StatelessWidget {
  const _GalleryThumb({required this.path, required this.isVideo});

  final String path;
  final bool isVideo;

  static bool _pathLooksLikeVideo(String p) {
    final lower = p.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.3gp');
  }

  @override
  Widget build(BuildContext context) {
    final video = isVideo || _pathLooksLikeVideo(path);
    if (video) {
      return const ColoredBox(
        color: Colors.black26,
        child: Center(
          child: Icon(
            LucideIcons.video,
            color: Colors.white,
            size: 22,
          ),
        ),
      );
    }
    return Image.file(File(path), fit: BoxFit.cover);
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.55),
        ),
        child: Icon(icon, color: Colors.white, size: 17),
      ),
    );
  }
}

class _CameraErrorState extends StatelessWidget {
  const _CameraErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.cameraOff, color: Colors.white70, size: 42),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white30),
              ),
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }
}
