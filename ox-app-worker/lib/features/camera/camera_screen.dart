import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../core/sync/evidence_sync.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../execution/execution_provider.dart';
import '../execution/native_camera_capture_screen.dart'
    show NativeCameraCaptureResult, NativeCameraCaptureScreen, NativeCameraMode;
import '../jobs/jobs_provider.dart';
import '../jobs/job_documents_provider.dart';

EvidenceGpsData? _gpsFromResult(NativeCameraCaptureResult r) {
  if (r.isVideo ||
      r.latitude == null ||
      r.longitude == null ||
      r.capturedAt == null) {
    return null;
  }
  return EvidenceGpsData(
    latitude: r.latitude!,
    longitude: r.longitude!,
    gpsAccuracy: r.gpsAccuracy,
    capturedAt: r.capturedAt!,
  );
}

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
          await Navigator.of(context).push<List<NativeCameraCaptureResult>>(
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
      if (result == null || result.isEmpty) {
        context.pop();
        return;
      }

      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => _CapturePreviewScreen(
            items: result,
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
    required this.items,
    this.selectedProjectId,
    this.selectedPhaseId,
    this.onDiscardExitSession,
  });

  final List<NativeCameraCaptureResult> items;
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
  late List<NativeCameraCaptureResult> _items;
  late final PageController _pageController;
  int _currentIndex = 0;
  final Map<String, VideoPlayerController> _videoControllers = {};
  final Map<String, Future<void>> _videoInits = {};

  /// When the job has multiple phases, the worker can change target on this sheet.
  String? _phasePickOverride;

  void _discardPreview() {
    for (final c in _videoControllers.values) {
      c.dispose();
    }
    _videoControllers.clear();
    _videoInits.clear();
    Navigator.of(context).pop();
    widget.onDiscardExitSession?.call();
  }

  @override
  void initState() {
    super.initState();
    _items = List<NativeCameraCaptureResult>.from(widget.items);
    _pageController = PageController(initialPage: 0);
    if (_items.isNotEmpty && _items[0].isVideo) {
      _initVideoController(_items[0].path);
    }
  }

  Future<void> _initVideoController(String path) async {
    if (_videoControllers.containsKey(path)) return;
    final controller = VideoPlayerController.file(File(path));
    _videoControllers[path] = controller;
    _videoInits[path] = controller.initialize().then((_) {
      if (mounted) {
        controller.setLooping(false);
        controller.pause();
      }
    });
    await _videoInits[path];
    if (mounted) setState(() {});
  }

  void _disposeVideoAtPath(String path) {
    final c = _videoControllers.remove(path);
    _videoInits.remove(path);
    c?.dispose();
  }

  void _onPageChanged(int i) {
    final previousIndex = _currentIndex;
    setState(() => _currentIndex = i);

    if (previousIndex < _items.length) {
      final prev = _items[previousIndex];
      if (prev.isVideo) {
        _videoControllers[prev.path]?.pause();
      }
    }
    if (i < _items.length && _items[i].isVideo) {
      _initVideoController(_items[i].path);
    }
  }

  void _removeAt(int index) {
    if (index < 0 || index >= _items.length) return;
    if (_items.length == 1) {
      _discardPreview();
      return;
    }

    final removedPath = _items[index].path;
    _disposeVideoAtPath(removedPath);

    setState(() {
      _items.removeAt(index);
    });

    var newIndex = _currentIndex;
    if (index < _currentIndex) {
      newIndex = _currentIndex - 1;
    } else if (index == _currentIndex && _currentIndex >= _items.length) {
      newIndex = _items.length - 1;
    }
    _currentIndex = newIndex.clamp(0, _items.length - 1);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.jumpToPage(_currentIndex);
    });
    setState(() {});
  }

  Future<void> _addMoreFromCamera() async {
    final initialMode =
        _items.isNotEmpty ? _items.last.mode : NativeCameraMode.photo;
    final more =
        await Navigator.of(context).push<List<NativeCameraCaptureResult>>(
      MaterialPageRoute(
        builder: (_) => NativeCameraCaptureScreen(
          initialMode: initialMode,
          availableModes: const {
            NativeCameraMode.photo,
            NativeCameraMode.video,
            NativeCameraMode.walkthrough,
          },
        ),
      ),
    );
    if (!mounted || more == null || more.isEmpty) return;
    setState(() => _items.addAll(more));
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _videoControllers.values) {
      c.dispose();
    }
    _videoControllers.clear();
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
    final active = eligible.where((p) => p.status == 'in_progress').toList();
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

  Future<void> _enqueueDraftForPhase(
    String phaseId,
    NativeCameraCaptureResult item, {
    required bool applyWalkthroughChecklist,
  }) async {
    final notifier = ref.read(evidenceDraftProvider(phaseId).notifier);
    final mime = _guessMime(item.path);
    if (item.isVideo) {
      notifier.setVideo(path: item.path, mimeType: mime);
    } else {
      notifier.setPhoto(path: item.path, mimeType: mime);
      final gps = _gpsFromResult(item);
      if (gps != null) {
        notifier.setGps(gps);
      }
    }
    if (item.mode == NativeCameraMode.walkthrough &&
        applyWalkthroughChecklist) {
      final aiItems = await ref.refresh(aiChecklistProvider(phaseId).future);
      final mapped = aiItems
          .map(
            (it) => AiWalkthroughChecklistItem(
              label: it.label,
              requiresPhoto: it.requiresPhoto,
              checked: true,
            ),
          )
          .toList();
      notifier.setAiWalkthroughChecklist(mapped);
    }
  }

  Future<void> _addToActivePhase() async {
    if (_items.isEmpty) return;
    final t = AppLocalizations.of(context)!;
    final active = _findActivePhase();
    final selectedProjectId = widget.selectedProjectId;

    JobModel? jobForPhase;
    if (selectedProjectId != null) {
      jobForPhase = await ref.read(jobDetailProvider(selectedProjectId).future);
      if (!mounted) return;
    }
    final effectivePhaseId = _resolvedPhaseId(jobForPhase);

    final batch = List<NativeCameraCaptureResult>.from(_items);
    final batchMetaId = DateTime.now().millisecondsSinceEpoch;
    final noteOpt =
        _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim();
    final sync = ref.read(evidenceSyncServiceProvider);

    try {
      final allScan = batch.every((e) => e.mode == NativeCameraMode.scan);

      if (allScan) {
        final projectId =
            widget.selectedProjectId ?? active?.jobId ?? _findTargetProjectId();
        if (projectId == null) {
          throw Exception(
              'Nenhum projeto ativo encontrado para anexar documento.');
        }
        for (final item in batch) {
          await sync.enqueueProjectDocumentUpload(
            projectId: projectId,
            sourcePath: item.path,
            fileName: item.path.split(RegExp(r'[\\/]')).last,
            docTypeApiValue: ProjectDocumentType.inspection.apiValue,
            camBatchId: batchMetaId,
            camBatchSize: batch.length,
          );
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.cameraBatchEnqueued(batch.length)),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
        context.go('/jobs/$projectId');
        unawaited(sync.flushQueue());
        return;
      }

      if (selectedProjectId != null && jobForPhase != null) {
        final selectable = _phasesSelectable(jobForPhase);
        if (selectable.isNotEmpty) {
          final selectedPhaseId = effectivePhaseId;
          if (selectedPhaseId == null) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(t.cameraNoActivePhase),
                backgroundColor: AppColors.warning,
              ),
            );
            return;
          }
          PhaseExecutionModel? phaseSnap = await ref.read<
              Future<PhaseExecutionModel?>>(
            phaseExecutionProvider(selectedPhaseId).future,
          );
          if (!mounted) return;
          if (phaseSnap == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(t.phaseErrorNotFound),
                backgroundColor: AppColors.error,
              ),
            );
            return;
          }
          if (phaseSnap.projectId != selectedProjectId) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(t.projectOverviewPhaseInvalid),
                backgroundColor: AppColors.error,
              ),
            );
            return;
          }
          if (phaseSnap.status == 'completed') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(t.projectOverviewPhaseCompletedNoMedia),
                backgroundColor: AppColors.warning,
              ),
            );
            return;
          }

          if (phaseSnap.status == 'pending') {
            await ref
                .read(startPhaseProvider(selectedPhaseId).notifier)
                .startPhase();
            if (!mounted) return;
            phaseSnap = await ref.read<Future<PhaseExecutionModel?>>(
              phaseExecutionProvider(selectedPhaseId).future,
            );
            if (!mounted) return;
            if (phaseSnap == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(t.phaseErrorNotFound),
                  backgroundColor: AppColors.error,
                ),
              );
              return;
            }
            if (phaseSnap.status != 'in_progress') {
              var wtApplied = false;
              for (final item in batch) {
                final applyWt =
                    item.mode == NativeCameraMode.walkthrough && !wtApplied;
                await _enqueueDraftForPhase(
                  selectedPhaseId,
                  item,
                  applyWalkthroughChecklist: applyWt,
                );
                if (item.mode == NativeCameraMode.walkthrough) {
                  wtApplied = true;
                }
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    t.cameraAddedToPhase(phaseSnap.name),
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
              Navigator.of(context).pop();
              context.go('/execution/$selectedPhaseId');
              return;
            }
          }

          if (phaseSnap.status != 'in_progress') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(t.projectOverviewPhaseNoMediaStatus),
                backgroundColor: AppColors.warning,
              ),
            );
            return;
          }

          for (final item in batch) {
            await sync.enqueuePhaseMediaUpload(
              phaseId: selectedPhaseId,
              sourcePath: item.path,
              mimeType: _guessMime(item.path),
              gps: _gpsFromResult(item),
              camBatchId: batchMetaId,
              camBatchSize: batch.length,
            );
          }
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(t.cameraBatchEnqueued(batch.length)),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.of(context).pop();
          context.go('/jobs/$selectedProjectId');
          unawaited(sync.flushQueue());
          return;
        }

        for (final item in batch) {
          await sync.enqueueProjectMediaUpload(
            projectId: selectedProjectId,
            sourcePath: item.path,
            mimeType: _guessMime(item.path),
            gps: _gpsFromResult(item),
            note: noteOpt,
            camBatchId: batchMetaId,
            camBatchSize: batch.length,
          );
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.cameraBatchEnqueued(batch.length)),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
        context.go('/jobs/$selectedProjectId');
        unawaited(sync.flushQueue());
        return;
      }

      if (active == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.cameraNoActivePhase),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }
      var wtApplied = false;
      for (final item in batch) {
        final applyWt =
            item.mode == NativeCameraMode.walkthrough && !wtApplied;
        await _enqueueDraftForPhase(
          active.phaseId,
          item,
          applyWalkthroughChecklist: applyWt,
        );
        if (item.mode == NativeCameraMode.walkthrough) {
          wtApplied = true;
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.cameraAddedToPhase(active.phaseName)),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
      context.go('/execution/${active.phaseId}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.cameraCaptureError('$e')),
            backgroundColor: AppColors.error,
          ),
        );
      }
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

  Widget _buildVideoPreviewForPath(String path) {
    final ctrl = _videoControllers[path];
    final init = _videoInits[path];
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
    if (_items.isEmpty) return false;
    if (_items.every((e) => e.mode == NativeCameraMode.scan)) return true;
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
    int itemCount,
  ) {
    final t = AppLocalizations.of(context)!;
    final batch = itemCount > 1;

    if (_items.every((e) => e.mode == NativeCameraMode.scan)) {
      return batch ? t.cameraSendBatchToProject(itemCount) : 'Enviar documento';
    }
    if (phaseLoading) return t.cameraPhaseLoading;
    if (widget.selectedProjectId != null && job != null) {
      final sel = _phasesSelectable(job);
      if (sel.isNotEmpty) {
        if (!canSubmit) return t.cameraNoActivePhaseShort;
        return batch ? t.cameraAddBatchToPhase(itemCount) : t.cameraAddToPhase;
      }
      return batch
          ? t.cameraSendBatchToProject(itemCount)
          : t.cameraSendToProject;
    }
    if (effectivePhaseId != null) {
      if (!canSubmit) return t.cameraNoActivePhaseShort;
      return batch ? t.cameraAddBatchToPhase(itemCount) : t.cameraAddToPhase;
    }
    if (widget.selectedProjectId != null) {
      return batch
          ? t.cameraSendBatchToProject(itemCount)
          : t.cameraSendToProject;
    }
    return activePhase != null
        ? (batch ? t.cameraAddBatchToPhase(itemCount) : t.cameraAddToPhase)
        : t.cameraNoActivePhaseShort;
  }

  NativeCameraCaptureResult get _currentItem => _items[_currentIndex];

  bool get _hideAddMore => _items.every((e) => e.mode == NativeCameraMode.scan);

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

    final selectable =
        job != null ? _phasesSelectable(job) : const <JobPhaseModel>[];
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

    final gps = _gpsFromResult(_currentItem);
    final showGps = gps != null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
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
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: _items.length,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, i) {
                      final item = _items[i];
                      return item.isVideo
                          ? _buildVideoPreviewForPath(item.path)
                          : Image.file(
                              File(item.path),
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(LucideIcons.imageOff,
                                    color: Colors.white38, size: 48),
                              ),
                            );
                    },
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Tooltip(
                      message: AppLocalizations.of(context)!.cameraDiscardItem,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: IconButton(
                          icon: const Icon(LucideIcons.trash2,
                              color: Colors.white),
                          onPressed: () => _removeAt(_currentIndex),
                        ),
                      ),
                    ),
                  ),
                  if (_items.length > 1)
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _items.length,
                          (i) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == _currentIndex
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              color: const Color(0xFF111111),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showGps) ...[
                    Row(
                      children: [
                        const Icon(LucideIcons.mapPin,
                            size: 13, color: AppColors.success),
                        const SizedBox(width: 6),
                        Text(
                          'GPS: ${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)}',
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
                  if (!_currentItem.isVideo &&
                      _currentItem.mode != NativeCameraMode.scan) ...[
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
                                    selectable
                                        .any((p) => p.id == effectivePhaseId)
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
                  if (phaseBannerName != null &&
                      phaseBannerName.isNotEmpty) ...[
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
                  if (!_hideAddMore) ...[
                    OutlinedButton.icon(
                      onPressed: _addMoreFromCamera,
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: Text(
                        AppLocalizations.of(context)!.cameraAddMore,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Tooltip(
                          message:
                              AppLocalizations.of(context)!.cameraDiscardItem,
                          child: OutlinedButton(
                            onPressed: _discardPreview,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white70,
                              side: const BorderSide(color: Colors.white24),
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.cameraDiscard,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: !canSubmit ? null : _addToActivePhase,
                          icon: const Icon(LucideIcons.plus, size: 16),
                          label: Text(
                            _primaryActionLabel(
                              context,
                              activePhase,
                              canSubmit,
                              phaseLoading,
                              job,
                              effectivePhaseId,
                              _items.length,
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
