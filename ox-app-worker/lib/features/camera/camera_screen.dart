import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../execution/execution_provider.dart';
import '../execution/native_camera_capture_screen.dart'
    show NativeCameraCaptureResult, NativeCameraCaptureScreen, NativeCameraMode;
import '../jobs/jobs_provider.dart';
import '../jobs/job_documents_provider.dart';

/// Extra for [GoRoute] `/camera/session`: use [projectId] only for projetos sem
/// fases (upload direto no projeto); com fases, envie [phaseId] para anexar à fase.
class CameraSessionArgs {
  const CameraSessionArgs({required this.projectId, this.phaseId});

  final String projectId;
  final String? phaseId;
}

// ── CameraScreen ─────────────────────────────────────────────────────────────

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key, this.selectedProjectId, this.selectedPhaseId});

  /// When set (from "Choose a Project"), capture/upload targets only this job.
  final String? selectedProjectId;

  /// When set with [selectedProjectId], mídia vai para esta fase (API de fase / rascunho).
  final String? selectedPhaseId;

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> {
  bool _busy = false;
  bool _autoOpenedPhotoCamera = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _autoOpenedPhotoCamera) return;
      _autoOpenedPhotoCamera = true;
      _capture();
    });
  }

  Future<void> _capture() async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      final result =
          await Navigator.of(context).push<NativeCameraCaptureResult>(
        MaterialPageRoute(
          builder: (_) => const NativeCameraCaptureScreen(
            initialMode: NativeCameraMode.photo,
            availableModes: {
              NativeCameraMode.scan,
              NativeCameraMode.walkthrough,
              NativeCameraMode.photo,
              NativeCameraMode.video,
            },
          ),
        ),
      );

      if (!mounted) return;
      if (result == null) {
        context.pop();
        return;
      }

      Position? gps;
      if (!result.isVideo) {
        final status = await Permission.locationWhenInUse.request();
        if (status.isGranted) {
          try {
            gps = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.high,
              timeLimit: const Duration(seconds: 5),
            );
          } catch (_) {}
        }
      }

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _CapturePreviewScreen(
            capture: result,
            gps: gps,
            selectedProjectId: widget.selectedProjectId,
            selectedPhaseId: widget.selectedPhaseId,
            onDiscardExitSession: () {
              if (context.mounted) context.pop();
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.cameraCaptureError('$e')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_busy)
              const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            if (_busy) const SizedBox(height: 12),
            if (_busy)
              Text(
                'Abrindo camera...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontFamily: 'Inter',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── _CapturePreviewScreen ────────────────────────────────────────────────────

class _CapturePreviewScreen extends ConsumerStatefulWidget {
  const _CapturePreviewScreen({
    required this.capture,
    this.gps,
    this.selectedProjectId,
    this.selectedPhaseId,
    this.onDiscardExitSession,
  });

  final NativeCameraCaptureResult capture;
  final Position? gps;
  final String? selectedProjectId;
  final String? selectedPhaseId;

  /// After closing the preview (discard/back), also pop `/camera/session` so the picker returns.
  final VoidCallback? onDiscardExitSession;

  @override
  ConsumerState<_CapturePreviewScreen> createState() =>
      _CapturePreviewScreenState();
}

class _CapturePreviewScreenState extends ConsumerState<_CapturePreviewScreen> {
  final _noteCtrl = TextEditingController();
  bool _saving = false;
  VideoPlayerController? _videoController;
  Future<void>? _videoInit;

  /// When the job has multiple phases, the worker can change target on this sheet.
  String? _phasePickOverride;

  void _discardPreview() {
    Navigator.of(context).pop();
    widget.onDiscardExitSession?.call();
  }

  @override
  void initState() {
    super.initState();
    if (widget.capture.isVideo) {
      _initVideoPreview();
    }
  }

  Future<void> _initVideoPreview() async {
    final path = widget.capture.path;
    final controller = VideoPlayerController.file(File(path));
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() {
      _videoController = controller;
      _videoInit = controller.initialize().then((_) {
        if (!mounted) return;
        controller.setLooping(false);
        controller.pause();
      });
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  List<JobPhaseModel> _phasesSelectable(JobModel job) {
    final list = job.phases.where((p) => p.status != 'completed').toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  String? _defaultPhaseId(JobModel job) {
    final eligible = job.phases
        .where((p) => p.status == 'in_progress' || p.status == 'pending')
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    if (eligible.isEmpty) {
      return job.phases.isNotEmpty ? job.phases.first.id : null;
    }
    final active =
        eligible.where((p) => p.status == 'in_progress').toList();
    return active.isNotEmpty ? active.first.id : eligible.first.id;
  }

  String? _resolvedPhaseId(JobModel? job) {
    if (job == null) return _phasePickOverride ?? widget.selectedPhaseId;
    final sel = _phasesSelectable(job);
    if (sel.isEmpty) return null;
    final preferred = _phasePickOverride ?? widget.selectedPhaseId;
    if (preferred != null && sel.any((p) => p.id == preferred)) {
      return preferred;
    }
    return _defaultPhaseId(job);
  }

  /// Alinha com o dashboard: aceita `in_progress` ou a primeira `pending` por [order].
  /// O backend só aceita upload em `in_progress`; para `pending`, a fila tenta
  /// `startPhase` antes do envio e usa rascunho se a fase ainda não estiver ativa.
  ({String jobId, String phaseId, String phaseName})? _findActivePhase() {
    final jobs = ref.read(activeJobsProvider).valueOrNull ?? [];
    final scoped = widget.selectedProjectId != null
        ? jobs.where((j) => j.id == widget.selectedProjectId)
        : jobs;
    for (final job in scoped) {
      final sorted = [...job.phases]
        ..sort((a, b) => a.order.compareTo(b.order));
      for (final phase in sorted) {
        if (phase.status == 'in_progress') {
          return (
            jobId: job.id,
            phaseId: phase.id,
            phaseName: phase.name,
          );
        }
      }
      for (final phase in sorted) {
        if (phase.status == 'pending') {
          return (
            jobId: job.id,
            phaseId: phase.id,
            phaseName: phase.name,
          );
        }
      }
    }
    return null;
  }

  String? _findTargetProjectId() {
    if (widget.selectedProjectId != null) return widget.selectedProjectId;
    final hit = _findActivePhase();
    if (hit != null) return hit.jobId;
    final jobs = ref.read(activeJobsProvider).valueOrNull ?? [];
    return jobs.isEmpty ? null : jobs.first.id;
  }

  Future<void> _enqueueDraftForPhase(String phaseId) async {
    final notifier = ref.read(evidenceDraftProvider(phaseId).notifier);
    final mime = _guessMime(widget.capture.path);
    if (widget.capture.isVideo) {
      notifier.setVideo(path: widget.capture.path, mimeType: mime);
    } else {
      notifier.setPhoto(path: widget.capture.path, mimeType: mime);
      if (widget.gps != null) {
        notifier.setGps(EvidenceGpsData(
          latitude: widget.gps!.latitude,
          longitude: widget.gps!.longitude,
          gpsAccuracy: widget.gps!.accuracy,
          capturedAt: DateTime.now(),
        ));
      }
    }
    if (widget.capture.mode == NativeCameraMode.walkthrough) {
      final aiItems = await ref.refresh(aiChecklistProvider(phaseId).future);
      final mapped = aiItems
          .map(
            (item) => AiWalkthroughChecklistItem(
              label: item.label,
              requiresPhoto: item.requiresPhoto,
              checked: true,
            ),
          )
          .toList();
      notifier.setAiWalkthroughChecklist(mapped);
    }
  }

  Future<void> _addToActivePhase() async {
    final active = _findActivePhase();
    final selectedProjectId = widget.selectedProjectId;

    JobModel? jobForPhase;
    if (selectedProjectId != null) {
      jobForPhase = await ref.read(jobDetailProvider(selectedProjectId).future);
    }
    final effectivePhaseId = _resolvedPhaseId(jobForPhase);

    setState(() => _saving = true);
    try {
      if (widget.capture.mode == NativeCameraMode.scan) {
        final projectId =
            widget.selectedProjectId ?? active?.jobId ?? _findTargetProjectId();
        if (projectId == null) {
          throw Exception(
              'Nenhum projeto ativo encontrado para anexar documento.');
        }
        final notifier = ref.read(projectDocumentsUploadProvider.notifier);
        await notifier.upload(
          projectId: projectId,
          filePath: widget.capture.path,
          fileName: widget.capture.path.split(RegExp(r'[\\/]')).last,
          type: ProjectDocumentType.inspection,
        );
      } else if (selectedProjectId != null && jobForPhase != null) {
        final selectable = _phasesSelectable(jobForPhase);
        if (selectable.isNotEmpty) {
          final selectedPhaseId = effectivePhaseId;
          if (selectedPhaseId == null) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.cameraNoActivePhase,
                ),
                backgroundColor: AppColors.warning,
              ),
            );
            return;
          }
          final phaseSnap =
              await ref.read(phaseExecutionProvider(selectedPhaseId).future);
          if (!mounted) return;
          if (phaseSnap == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.phaseErrorNotFound),
                backgroundColor: AppColors.error,
              ),
            );
            return;
          }
          if (phaseSnap.projectId != selectedProjectId) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.projectOverviewPhaseInvalid,
                ),
                backgroundColor: AppColors.error,
              ),
            );
            return;
          }
          if (phaseSnap.status == 'completed') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!
                      .projectOverviewPhaseCompletedNoMedia,
                ),
                backgroundColor: AppColors.warning,
              ),
            );
            return;
          }
          final mime = _guessMime(widget.capture.path);
          final gps = widget.gps == null
              ? null
              : EvidenceGpsData(
                  latitude: widget.gps!.latitude,
                  longitude: widget.gps!.longitude,
                  gpsAccuracy: widget.gps!.accuracy,
                  capturedAt: DateTime.now(),
                );

          var uploadedToServer = false;
          PhaseExecutionModel? refreshed;

          if (phaseSnap.status == 'in_progress') {
            await ref.read(evidenceUploadProvider.notifier).uploadEvidence(
                  selectedPhaseId,
                  widget.capture.path,
                  mime,
                  gps: gps,
                );
            uploadedToServer = true;
          } else if (phaseSnap.status == 'pending') {
            await ref
                .read(startPhaseProvider(selectedPhaseId).notifier)
                .startPhase();
            if (!mounted) return;
            ref.invalidate(phaseExecutionProvider(selectedPhaseId));
            refreshed =
                await ref.read(phaseExecutionProvider(selectedPhaseId).future);
            if (!mounted) return;
            if (refreshed?.status == 'in_progress') {
              await ref.read(evidenceUploadProvider.notifier).uploadEvidence(
                    selectedPhaseId,
                    widget.capture.path,
                    mime,
                    gps: gps,
                  );
              uploadedToServer = true;
            } else {
              await _enqueueDraftForPhase(selectedPhaseId);
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.projectOverviewPhaseNoMediaStatus,
                ),
                backgroundColor: AppColors.warning,
              ),
            );
            return;
          }

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.cameraAddedToPhase(phaseSnap.name),
              ),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.of(context).pop();
          final draftOnly =
              phaseSnap.status == 'pending' && !uploadedToServer;
          if (draftOnly) {
            context.go('/execution/$selectedPhaseId');
          } else {
            context.go('/jobs/$selectedProjectId');
          }
          return;
        }

        final upload = ref.read(projectEvidenceUploadProvider.notifier);
        final gps = widget.gps == null
            ? null
            : EvidenceGpsData(
                latitude: widget.gps!.latitude,
                longitude: widget.gps!.longitude,
                gpsAccuracy: widget.gps!.accuracy,
                capturedAt: DateTime.now(),
              );
        await upload.uploadEvidence(
          selectedProjectId,
          widget.capture.path,
          _guessMime(widget.capture.path),
          gps: gps,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
      } else {
        if (active == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.cameraNoActivePhase,
              ),
              backgroundColor: AppColors.warning,
            ),
          );
          return;
        }
        await _enqueueDraftForPhase(active.phaseId);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.capture.mode == NativeCameraMode.scan
                ? 'Documento enviado com sucesso.'
                : selectedProjectId != null
                    ? 'Evidencia enviada para o projeto.'
                    : AppLocalizations.of(context)!
                        .cameraAddedToPhase(active?.phaseName ?? 'fase'),
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
      if (widget.capture.mode == NativeCameraMode.scan) {
        final projectId =
            widget.selectedProjectId ?? active?.jobId ?? _findTargetProjectId();
        if (projectId != null) {
          context.go('/jobs/$projectId');
        } else {
          context.go('/home');
        }
      } else if (selectedProjectId != null) {
        context.go('/jobs/$selectedProjectId');
      } else {
        context.go('/execution/${active!.phaseId}');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _guessMime(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.mp4')) return 'video/mp4';
    if (p.endsWith('.mov')) return 'video/quicktime';
    if (p.endsWith('.m4v')) return 'video/mp4';
    if (p.endsWith('.webm')) return 'video/webm';
    if (p.endsWith('.3gp')) return 'video/3gpp';
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    if (p.endsWith('.heic') || p.endsWith('.heif')) return 'image/jpeg';
    return 'image/jpeg';
  }

  Widget _buildVideoPreview(BuildContext context) {
    final ctrl = _videoController;
    final init = _videoInit;
    if (ctrl == null || init == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 2,
        ),
      );
    }
    return FutureBuilder<void>(
      future: init,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 2,
            ),
          );
        }
        if (snapshot.hasError || !ctrl.value.isInitialized) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.video, color: Colors.white38, size: 48),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context)!.cameraCapturedVideo,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    fontFamily: 'Inter',
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: ctrl.value.size.width,
                height: ctrl.value.size.height,
                child: VideoPlayer(ctrl),
              ),
            ),
            Center(
              child: IconButton(
                iconSize: 56,
                color: Colors.white70,
                onPressed: () {
                  if (ctrl.value.isPlaying) {
                    ctrl.pause();
                  } else {
                    ctrl.play();
                  }
                  setState(() {});
                },
                icon: Icon(
                  ctrl.value.isPlaying ? LucideIcons.pause : LucideIcons.play,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  bool _canSubmitMedia(
    ({String jobId, String phaseId, String phaseName})? activePhase,
    AsyncValue<PhaseExecutionModel?>? explicitPhase,
    bool phaseLoading,
    JobModel? job,
    String? effectivePhaseId,
  ) {
    if (widget.capture.mode == NativeCameraMode.scan) return true;
    if (phaseLoading) return false;
    if (widget.selectedProjectId != null && job != null) {
      final sel = _phasesSelectable(job);
      if (sel.isEmpty) return true;
      if (effectivePhaseId == null) return false;
      final s = explicitPhase?.valueOrNull?.status;
      if (s == null) return false;
      if (s == 'completed') return false;
      return s == 'pending' || s == 'in_progress';
    }
    if (effectivePhaseId != null) {
      final s = explicitPhase?.valueOrNull?.status;
      if (s == null) return false;
      if (s == 'completed') return false;
      return s == 'pending' || s == 'in_progress';
    }
    if (widget.selectedProjectId != null) return true;
    return activePhase != null;
  }

  String _primaryActionLabel(
    BuildContext context,
    ({String jobId, String phaseId, String phaseName})? activePhase,
    bool canSubmit,
    bool phaseLoading,
    JobModel? job,
    String? effectivePhaseId,
  ) {
    final t = AppLocalizations.of(context)!;
    if (widget.capture.mode == NativeCameraMode.scan) {
      return 'Enviar documento';
    }
    if (phaseLoading) return t.cameraPhaseLoading;
    if (widget.selectedProjectId != null && job != null) {
      final sel = _phasesSelectable(job);
      if (sel.isNotEmpty) {
        return canSubmit ? t.cameraAddToPhase : t.cameraNoActivePhaseShort;
      }
      return t.cameraSendToProject;
    }
    if (effectivePhaseId != null) {
      return canSubmit ? t.cameraAddToPhase : t.cameraNoActivePhaseShort;
    }
    if (widget.selectedProjectId != null) {
      return t.cameraSendToProject;
    }
    return activePhase != null ? t.cameraAddToPhase : t.cameraNoActivePhaseShort;
  }

  @override
  Widget build(BuildContext context) {
    final activePhase = _findActivePhase();
    final job = widget.selectedProjectId != null
        ? ref.watch(jobDetailProvider(widget.selectedProjectId!)).valueOrNull
        : null;
    final effectivePhaseId = _resolvedPhaseId(job);
    final explicitPhase = effectivePhaseId != null
        ? ref.watch(phaseExecutionProvider(effectivePhaseId))
        : null;
    final phaseLoading = effectivePhaseId != null &&
        job != null &&
        _phasesSelectable(job).isNotEmpty &&
        (explicitPhase == null || explicitPhase.isLoading);
    final canSubmit = _canSubmitMedia(
      activePhase,
      explicitPhase,
      phaseLoading,
      job,
      effectivePhaseId,
    );
    final file = File(widget.capture.path);

    final selectable = job != null ? _phasesSelectable(job) : const <JobPhaseModel>[];
    String? phaseBannerName;
    if (job != null && effectivePhaseId != null) {
      for (final p in job.phases) {
        if (p.id == effectivePhaseId) {
          phaseBannerName = p.name;
          break;
        }
      }
    }
    phaseBannerName ??=
        effectivePhaseId != null ? explicitPhase?.valueOrNull?.name : null;
    phaseBannerName ??= activePhase?.phaseName;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon:
                        const Icon(LucideIcons.arrowLeft, color: Colors.white),
                    onPressed: _discardPreview,
                  ),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.cameraPreviewTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),

            // Preview
            Expanded(
              child: widget.capture.isVideo
                  ? _buildVideoPreview(context)
                  : Image.file(
                      file,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(LucideIcons.imageOff,
                            color: Colors.white38, size: 48),
                      ),
                    ),
            ),

            // Bottom sheet
            Container(
              color: const Color(0xFF111111),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // GPS indicator
                  if (widget.gps != null) ...[
                    Row(
                      children: [
                        const Icon(LucideIcons.mapPin,
                            size: 13, color: AppColors.success),
                        const SizedBox(width: 6),
                        Text(
                          'GPS: ${widget.gps!.latitude.toStringAsFixed(5)}, ${widget.gps!.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                            color: AppColors.success,
                            fontSize: 11,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // AI caption hint
                  if (!widget.capture.isVideo &&
                      widget.capture.mode != NativeCameraMode.scan) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.sparkles,
                            size: 16,
                            color: AppColors.primary.withValues(alpha: 0.95),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)!.cameraAiCaptionHint,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12,
                                height: 1.35,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (widget.selectedProjectId != null &&
                      job != null &&
                      selectable.length > 1) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        AppLocalizations.of(context)!.cameraTargetPhaseLabel,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            dropdownColor: const Color(0xFF2C2C2E),
                            value: effectivePhaseId != null &&
                                    selectable.any((p) => p.id == effectivePhaseId)
                                ? effectivePhaseId
                                : null,
                            hint: Text(
                              AppLocalizations.of(context)!.cameraPhaseLoading,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 13,
                                fontFamily: 'Inter',
                              ),
                            ),
                            icon: const Icon(
                              LucideIcons.chevronsUpDown,
                              color: Colors.white54,
                              size: 18,
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontFamily: 'Inter',
                            ),
                            items: selectable
                                .map(
                                  (p) => DropdownMenuItem<String>(
                                    value: p.id,
                                    child: Text(
                                      '${p.order}. ${p.name}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              if (id == null) return;
                              setState(() => _phasePickOverride = id);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Active / selected phase info
                  if (phaseBannerName != null && phaseBannerName.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(LucideIcons.zap,
                              size: 13, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)!
                                  .cameraActivePhase(phaseBannerName),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _saving ? null : _discardPreview,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white70,
                            side: const BorderSide(color: Colors.white24),
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child:
                              Text(AppLocalizations.of(context)!.cameraDiscard),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed:
                              _saving || !canSubmit ? null : _addToActivePhase,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(LucideIcons.plus, size: 16),
                          label: Text(
                            _primaryActionLabel(
                              context,
                              activePhase,
                              canSubmit,
                              phaseLoading,
                              job,
                              effectivePhaseId,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                canSubmit ? AppColors.primary : Colors.white24,
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
