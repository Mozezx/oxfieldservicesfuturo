import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_button.dart';
import '../../l10n/app_localizations.dart';
import '../jobs/jobs_provider.dart';
import 'execution_provider.dart';
import 'native_camera_helpers.dart';

class ProjectDirectWorkScreen extends ConsumerStatefulWidget {
  const ProjectDirectWorkScreen({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectDirectWorkScreen> createState() =>
      _ProjectDirectWorkScreenState();
}

class _ProjectDirectWorkScreenState
    extends ConsumerState<ProjectDirectWorkScreen> {
  static final Map<String, String?> _addressCache = <String, String?>{};
  final _picker = ImagePicker();
  bool _savingChecklist = false;

  String _guessMime(String path, {required bool video}) {
    final p = path.toLowerCase();
    if (video) {
      if (p.endsWith('.mov')) return 'video/quicktime';
      return 'video/mp4';
    }
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<EvidenceGpsData?> _captureGps() async {
    final perm = await Permission.location.request();
    if (!perm.isGranted) return null;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 15),
    );
    return EvidenceGpsData(
      latitude: pos.latitude,
      longitude: pos.longitude,
      capturedAt: DateTime.now(),
      gpsAccuracy: pos.accuracy,
    );
  }

  Future<void> _pickAndUpload({required bool video}) async {
    final t = AppLocalizations.of(context)!;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: Text(t.profilePhotoCamera),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: Text(t.profilePhotoGallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    XFile? file;
    if (source == ImageSource.camera) {
      file = video
          ? await openNativeCameraVideo(context)
          : await openNativeCameraPhoto(context);
    } else if (video) {
      file = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(seconds: 90),
      );
    } else {
      file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
      );
    }
    if (file == null || !mounted) return;

    final gps = await _captureGps();
    try {
      await ref.read(projectEvidenceUploadProvider.notifier).uploadEvidence(
            widget.projectId,
            file.path,
            _guessMime(file.path, video: video),
            gps: gps,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.uploadSuccess),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserErrorMessage.from(e, Localizations.localeOf(context))),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _toggleChecklist(
    ProjectChecklistItemModel item,
    List<ProjectChecklistItemModel> list,
  ) async {
    setState(() => _savingChecklist = true);
    final updated = list
        .map((e) => e.id == item.id ? e.copyWith(done: !e.done) : e)
        .toList();
    try {
      await ref
          .read(projectChecklistUpdateProvider.notifier)
          .saveChecklist(widget.projectId, updated);
    } finally {
      if (mounted) setState(() => _savingChecklist = false);
    }
  }

  Future<String?> _resolveAddress(double latitude, double longitude) async {
    final cacheKey = '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';
    if (_addressCache.containsKey(cacheKey)) {
      return _addressCache[cacheKey];
    }
    try {
      final response = await Dio(
        BaseOptions(
          headers: const {'User-Agent': 'ox-field-services-worker/1.0'},
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      ).get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude.toStringAsFixed(7),
          'lon': longitude.toStringAsFixed(7),
          'accept-language': 'pt-BR,pt,en',
        },
      );
      final address = response.data?['display_name']?.toString().trim();
      final out = (address != null && address.isNotEmpty) ? address : null;
      _addressCache[cacheKey] = out;
      return out;
    } catch (_) {
      _addressCache[cacheKey] = null;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final jobAsync = ref.watch(jobDetailProvider(widget.projectId));
    final checklistAsync = ref.watch(projectChecklistProvider(widget.projectId));
    final evidencesAsync =
        ref.watch(projectDirectEvidencesProvider(widget.projectId));
    final uploadState = ref.watch(projectEvidenceUploadProvider);

    return Scaffold(
      appBar: OxAppBar(title: t.jobContinueExecution),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(jobDetailProvider(widget.projectId));
          ref.invalidate(projectChecklistProvider(widget.projectId));
          ref.invalidate(projectDirectEvidencesProvider(widget.projectId));
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            jobAsync.when(
              loading: () => const LinearProgressIndicator(color: AppColors.primary),
              error: (e, _) => Text(
                UserErrorMessage.from(e, Localizations.localeOf(context)),
                style: const TextStyle(color: AppColors.error),
              ),
              data: (job) => Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    if (job.location.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        job.location,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.phaseChecklist,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 8),
            checklistAsync.when(
              loading: () =>
                  const LinearProgressIndicator(color: AppColors.primary),
              error: (e, _) => Text(
                UserErrorMessage.from(e, Localizations.localeOf(context)),
                style: const TextStyle(color: AppColors.error),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Text(
                    t.jobNoPhasesRegistered,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontFamily: 'Inter',
                    ),
                  );
                }
                return Column(
                  children: items
                      .map(
                        (item) => CheckboxListTile(
                          value: item.done,
                          activeColor: AppColors.primary,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: _savingChecklist
                              ? null
                              : (_) => _toggleChecklist(item, items),
                          title: Text(
                            item.requiresPhoto
                                ? '${item.label} (${t.phaseAiChecklistRequiresPhoto})'
                                : item.label,
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OxButton(
                    label: t.phaseAddPhotoOrVideo,
                    icon: LucideIcons.camera,
                    isLoading: uploadState is AsyncLoading,
                    onPressed: uploadState is AsyncLoading
                        ? null
                        : () => _pickAndUpload(video: false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OxButton(
                    label: 'Video',
                    icon: LucideIcons.video,
                    variant: OxButtonVariant.secondary,
                    isLoading: uploadState is AsyncLoading,
                    onPressed: uploadState is AsyncLoading
                        ? null
                        : () => _pickAndUpload(video: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              t.phaseEvidences,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 8),
            evidencesAsync.when(
              loading: () =>
                  const LinearProgressIndicator(color: AppColors.primary),
              error: (e, _) => Text(
                UserErrorMessage.from(e, Localizations.localeOf(context)),
                style: const TextStyle(color: AppColors.error),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Text(
                    t.homeNoRecentActivity,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontFamily: 'Inter',
                    ),
                  );
                }
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final ev = items[i];
                    final coords = ev.latitude != null && ev.longitude != null
                        ? '${ev.latitude!.toStringAsFixed(5)}, ${ev.longitude!.toStringAsFixed(5)}'
                        : null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ev.type.startsWith('video/')
                                ? Container(
                                    width: double.infinity,
                                    color: AppColors.surface2,
                                    child: const Center(
                                      child: Icon(
                                        LucideIcons.playCircle,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: ev.url,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    errorWidget: (_, __, ___) => Container(
                                      color: AppColors.surface2,
                                      child: const Icon(LucideIcons.imageOff),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (coords == null)
                          const Text(
                            'Sem localização',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.textTertiary,
                              fontFamily: 'Inter',
                            ),
                          )
                        else
                          FutureBuilder<String?>(
                            future: _resolveAddress(ev.latitude!, ev.longitude!),
                            builder: (context, snapshot) {
                              final address = snapshot.data;
                              return Text(
                                address != null && address.isNotEmpty
                                    ? address
                                    : coords,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textTertiary,
                                  fontFamily: 'Inter',
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
