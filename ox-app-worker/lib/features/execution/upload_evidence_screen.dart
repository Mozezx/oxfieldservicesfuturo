import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/widgets/ox_button.dart';
import '../../l10n/app_localizations.dart';
import 'execution_provider.dart';
import 'native_camera_helpers.dart';

class UploadEvidenceScreen extends ConsumerStatefulWidget {
  const UploadEvidenceScreen({super.key, required this.phaseId});

  final String phaseId;

  @override
  ConsumerState<UploadEvidenceScreen> createState() =>
      _UploadEvidenceScreenState();
}

class _UploadEvidenceScreenState extends ConsumerState<UploadEvidenceScreen> {
  final _picker = ImagePicker();
  XFile? _selectedPhoto;
  XFile? _selectedVideo;
  Duration? _selectedVideoDuration;
  VideoPlayerController? _videoPreviewController;
  Future<void>? _videoPreviewInit;
  _GpsCaptureStatus _gpsStatus = _GpsCaptureStatus.idle;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(evidenceDraftProvider(widget.phaseId));
    if (draft.gps != null) {
      _gpsStatus = _GpsCaptureStatus.success;
    }
    if (draft.photoPath != null) {
      _selectedPhoto = XFile(draft.photoPath!);
    }
    if (draft.videoPath != null) {
      _selectedVideo = XFile(draft.videoPath!);
      _readVideoDuration(draft.videoPath!).then((duration) {
        if (!mounted) return;
        setState(() => _selectedVideoDuration = duration);
      }).catchError((_) {});
      _initVideoPreview(draft.videoPath!);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      XFile? file;
      if (source == ImageSource.camera) {
        file = await openNativeCameraPhoto(context);
      } else {
        file = await _picker.pickImage(
          source: source,
          imageQuality: 85,
          maxWidth: 1920,
        );
      }
      if (file != null) {
        final mime = _resolveMimeType(file, fallback: 'image/jpeg');
        setState(() => _selectedPhoto = file);
        ref
            .read(evidenceDraftProvider(widget.phaseId).notifier)
            .setPhoto(path: file.path, mimeType: mime);
        _startGpsCapture();
      }
    } catch (_) {}
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      XFile? file;
      if (source == ImageSource.camera) {
        file = await openNativeCameraVideo(context);
      } else {
        file = await _picker.pickVideo(
          source: source,
          maxDuration: const Duration(seconds: 90),
        );
      }
      if (file == null) return;

      final duration = await _readVideoDuration(file.path);
      if (!mounted) return;

      if (duration < const Duration(seconds: 30) ||
          duration > const Duration(seconds: 90)) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.uploadVideoDurationInvalid),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      setState(() {
        _selectedVideo = file;
        _selectedVideoDuration = duration;
      });
      ref.read(evidenceDraftProvider(widget.phaseId).notifier).setVideo(
            path: file.path,
            mimeType: _resolveMimeType(file, fallback: 'video/mp4'),
          );
      await _initVideoPreview(file.path);
      _startGpsCapture();
    } catch (_) {}
  }

  Future<void> _startGpsCapture() async {
    setState(() => _gpsStatus = _GpsCaptureStatus.fetching);
    final status = await Permission.locationWhenInUse.request();
    if (!mounted) return;

    if (status.isDenied || status.isPermanentlyDenied || status.isRestricted) {
      setState(() => _gpsStatus = _GpsCaptureStatus.unavailable);
      if (status.isPermanentlyDenied) {
        _showLocationPermissionSnackBar(openSettings: true);
      } else {
        _showLocationPermissionSnackBar(openSettings: false);
      }
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 5));
      if (!mounted) return;
      ref.read(evidenceDraftProvider(widget.phaseId).notifier).setGps(
            EvidenceGpsData(
              latitude: position.latitude,
              longitude: position.longitude,
              gpsAccuracy: position.accuracy,
              capturedAt: DateTime.now(),
            ),
          );
      setState(() => _gpsStatus = _GpsCaptureStatus.success);
    } catch (_) {
      if (!mounted) return;
      setState(() => _gpsStatus = _GpsCaptureStatus.unavailable);
    }
  }

  void _showLocationPermissionSnackBar({required bool openSettings}) {
    final action = openSettings
        ? const SnackBarAction(
            label: 'Configuracoes',
            onPressed: openAppSettings,
          )
        : null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Ative a localizacao nas configuracoes para registrar onde a foto foi tirada.',
        ),
        action: action,
      ),
    );
  }

  Widget _buildGpsStatusBadge() {
    switch (_gpsStatus) {
      case _GpsCaptureStatus.fetching:
        return const _GpsBadge(
          icon: SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          label: 'Obtendo localizacao',
        );
      case _GpsCaptureStatus.success:
        return const _GpsBadge(
          icon: Icon(Icons.location_on, size: 14, color: Colors.green),
          label: 'Localizacao capturada',
        );
      case _GpsCaptureStatus.unavailable:
        return const _GpsBadge(
          icon:
              Icon(Icons.location_off, size: 14, color: AppColors.textDisabled),
          label: 'Sem localizacao',
        );
      case _GpsCaptureStatus.idle:
        return const SizedBox.shrink();
    }
  }

  Future<void> _initVideoPreview(String path) async {
    await _videoPreviewController?.dispose();
    final controller = VideoPlayerController.file(File(path));
    final init = controller.initialize().then((_) {
      controller.setLooping(false);
      controller.pause();
    });
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() {
      _videoPreviewController = controller;
      _videoPreviewInit = init;
    });
  }

  Future<Duration> _readVideoDuration(String path) async {
    final controller = VideoPlayerController.file(File(path));
    try {
      await controller.initialize();
      return controller.value.duration;
    } finally {
      await controller.dispose();
    }
  }

  Future<void> _saveAndReturn() async {
    final draft = ref.read(evidenceDraftProvider(widget.phaseId));
    if (!draft.hasRequiredMedia) return;
    if (!mounted) return;
    context.pop();
  }

  String _resolveMimeType(XFile file, {required String fallback}) {
    final lower = file.name.toLowerCase();
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.mov')) return 'video/quicktime';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return fallback;
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    final padded = seconds.toString().padLeft(2, '0');
    return '$minutes:$padded';
  }

  @override
  void dispose() {
    _videoPreviewController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final draft = ref.watch(evidenceDraftProvider(widget.phaseId));
    final hasLocalPhoto = _selectedPhoto != null || draft.photoPath != null;
    final hasLocalVideo = _selectedVideo != null || draft.videoPath != null;
    final selectedCount = (hasLocalPhoto ? 1 : 0) + (hasLocalVideo ? 1 : 0);
    final hasRequiredMedia = hasLocalPhoto && hasLocalVideo;
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Text(
          t.uploadTitle(selectedCount),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.divider),
        ),
      ),
      body: Column(
        children: [
          // Preview grid
          Expanded(
            child: selectedCount == 0
                ? Container(
                    decoration:
                        const BoxDecoration(gradient: AppGradients.surface),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.camera,
                              color: AppColors.textDisabled, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            t.uploadNoMediaSelected,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter',
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            t.uploadNeedPhotoAndVideo,
                            style: const TextStyle(
                              color: AppColors.textDisabled,
                              fontFamily: 'Inter',
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (_selectedPhoto != null)
                        _MediaPreviewCard(
                          title: t.uploadSelectedPhoto,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(_selectedPhoto!.path),
                              height: 180,
                              fit: BoxFit.cover,
                            ),
                          ),
                          onRemove: () => setState(() {
                            _selectedPhoto = null;
                            ref
                                .read(evidenceDraftProvider(widget.phaseId)
                                    .notifier)
                                .clearPhoto();
                          }),
                        ),
                      if (_selectedVideo != null)
                        _MediaPreviewCard(
                          title: _selectedVideoDuration == null
                              ? t.uploadSelectedVideo
                              : t.uploadSelectedVideoWithDuration(
                                  _formatDuration(_selectedVideoDuration!),
                                ),
                          child: Container(
                            height: 180,
                            decoration: BoxDecoration(
                              color: AppColors.surface2,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: (_videoPreviewController != null &&
                                      _videoPreviewInit != null)
                                  ? FutureBuilder<void>(
                                      future: _videoPreviewInit,
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState !=
                                            ConnectionState.done) {
                                          return const Center(
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.textSecondary,
                                            ),
                                          );
                                        }
                                        if (!_videoPreviewController!
                                            .value.isInitialized) {
                                          return const Center(
                                            child: Icon(
                                              LucideIcons.video,
                                              color: AppColors.textSecondary,
                                              size: 36,
                                            ),
                                          );
                                        }
                                        return Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.cover,
                                              child: SizedBox(
                                                width: _videoPreviewController!
                                                    .value.size.width,
                                                height: _videoPreviewController!
                                                    .value.size.height,
                                                child: VideoPlayer(
                                                    _videoPreviewController!),
                                              ),
                                            ),
                                            const Center(
                                              child: Icon(
                                                LucideIcons.play,
                                                color: Colors.white70,
                                                size: 42,
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    )
                                  : const Center(
                                      child: Icon(
                                        LucideIcons.video,
                                        color: AppColors.textSecondary,
                                        size: 36,
                                      ),
                                    ),
                            ),
                          ),
                          onRemove: () => setState(() {
                            _selectedVideo = null;
                            _selectedVideoDuration = null;
                            _videoPreviewController?.dispose();
                            _videoPreviewController = null;
                            _videoPreviewInit = null;
                            ref
                                .read(evidenceDraftProvider(widget.phaseId)
                                    .notifier)
                                .clearVideo();
                          }),
                        ),
                    ],
                  ),
          ),

          // Bottom controls
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(LucideIcons.camera, size: 18),
                        label: Text(t.uploadTakePhoto),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.divider),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(LucideIcons.image, size: 18),
                        label: Text(t.uploadFromGallery),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.divider),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickVideo(ImageSource.camera),
                        icon: const Icon(LucideIcons.video, size: 18),
                        label: Text(t.uploadRecordVideo),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.divider),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickVideo(ImageSource.gallery),
                        icon: const Icon(LucideIcons.folder, size: 18),
                        label: Text(t.uploadVideoFromGallery),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.divider),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (hasRequiredMedia)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Text(
                      'Ao confirmar, as evidencias ficam salvas no aparelho e serao enviadas quando houver internet.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontFamily: 'Inter',
                        fontSize: 12,
                      ),
                    ),
                  ),
                if (hasLocalPhoto || hasLocalVideo)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildGpsStatusBadge(),
                  ),
                const SizedBox(height: 4),
                OxButton(
                  label: t.uploadConfirmRequired,
                  icon: LucideIcons.upload,
                  onPressed: hasRequiredMedia ? _saveAndReturn : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _GpsCaptureStatus { idle, fetching, success, unavailable }

class _GpsBadge extends StatelessWidget {
  const _GpsBadge({required this.icon, required this.label});

  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaPreviewCard extends StatelessWidget {
  const _MediaPreviewCard({
    required this.title,
    required this.child,
    required this.onRemove,
  });

  final String title;
  final Widget child;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
          child,
        ],
      ),
    );
  }
}
