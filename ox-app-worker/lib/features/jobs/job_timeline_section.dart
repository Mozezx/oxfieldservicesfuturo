import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_button.dart';
import '../../l10n/app_localizations.dart';
import 'job_timeline_models.dart';
import 'job_timeline_provider.dart';

/// Valores aceites por `GET /projects/:id/timeline` (query `types`, CSV).
const _kTimelineTypes = <String>[
  'phase_started',
  'evidence_uploaded',
  'phase_validated',
  'phase_rejected',
  'payment_released',
  'worker_comment',
];

String _typeTitle(AppLocalizations l, String type) {
  switch (type) {
    case 'evidence_uploaded':
      return l.jobTimelineTypeEvidenceUploaded;
    case 'worker_comment':
      return l.jobTimelineTypeWorkerComment;
    case 'phase_started':
      return l.jobTimelineTypePhaseStarted;
    case 'phase_validated':
      return l.jobTimelineTypePhaseValidated;
    case 'phase_rejected':
      return l.jobTimelineTypePhaseRejected;
    case 'payment_released':
      return l.jobTimelineTypePaymentReleased;
    default:
      return type;
  }
}

IconData _typeIcon(String type) {
  switch (type) {
    case 'evidence_uploaded':
      return LucideIcons.image;
    case 'worker_comment':
      return LucideIcons.messageCircle;
    case 'phase_started':
      return LucideIcons.playCircle;
    case 'phase_validated':
      return LucideIcons.checkCircle2;
    case 'phase_rejected':
      return LucideIcons.xCircle;
    case 'payment_released':
      return LucideIcons.euro;
    default:
      return LucideIcons.circle;
  }
}

bool _isVideoMime(String? mime) {
  if (mime == null) return false;
  return mime.toLowerCase().startsWith('video/');
}

/// Lista compacta da linha do tempo do projeto (worker).
class JobTimelineSection extends ConsumerWidget {
  const JobTimelineSection({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final async = ref.watch(jobTimelineProvider(projectId));
    final fmt = DateFormat('dd/MM HH:mm');
    final filterActive =
        async.valueOrNull?.activeTypes.isNotEmpty ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.jobTimelineSection,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  fontFamily: 'Inter',
                ),
              ),
            ),
            IconButton(
              tooltip: l.jobTimelineFilter,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: () => _openFilter(context, ref, projectId),
              icon: Icon(
                LucideIcons.listFilter,
                size: 20,
                color: filterActive ? AppColors.accent : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              ),
            ),
          ),
          error: (e, _) => Text(
            '$e',
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
          data: (data) {
            if (data.events.isEmpty) {
              return Text(
                l.jobTimelineEmpty,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontFamily: 'Inter',
                ),
              );
            }

            return Column(
              children: [
                for (final e in data.events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _CompactEventTile(
                      event: e,
                      timeLabel: fmt.format(e.timestamp),
                      onEvidence: (ev) => _pushEvidence(context, ev),
                      onEvidenceId: (id) => _pushEvidenceById(context, id),
                      onPhase: (id) => context.push('/execution/$id'),
                    ),
                  ),
                if (data.nextCursor != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Center(
                      child: data.loadingMore
                          ? const SizedBox(
                              height: 28,
                              width: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accent,
                              ),
                            )
                          : TextButton(
                              onPressed: () => ref
                                  .read(jobTimelineProvider(projectId).notifier)
                                  .loadMore(),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.accent,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                l.jobTimelineLoadMore,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

Future<void> _openFilter(
  BuildContext context,
  WidgetRef ref,
  String projectId,
) async {
  final l = AppLocalizations.of(context)!;
  final initial =
      ref.read(jobTimelineProvider(projectId)).valueOrNull?.activeTypes ?? {};
  var selected = Set<String>.from(initial);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: 16 + MediaQuery.paddingOf(ctx).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.jobTimelineFilterTitle,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.jobTimelineFilterHint,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final t in _kTimelineTypes)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _typeTitle(l, t),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontFamily: 'Inter',
                            fontSize: 14,
                          ),
                        ),
                        value: selected.contains(t),
                        onChanged: (on) {
                          setModalState(() {
                            if (on == true) {
                              selected.add(t);
                            } else {
                              selected.remove(t);
                            }
                          });
                        },
                      ),
                    const SizedBox(height: 14),
                    OxButton(
                      label: l.jobTimelineApply,
                      icon: LucideIcons.check,
                      onPressed: () async {
                        await ref
                            .read(jobTimelineProvider(projectId).notifier)
                            .setTypes(selected);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

void _pushEvidence(BuildContext context, TimelineEvent e) {
  final ev = e.evidence;
  if (ev == null) return;
  final url = ApiEndpoints.resolvePublicMediaUrl(ev.fileUrl);
  final type = e.mimeType ?? 'image/jpeg';
  final q = <String, String>{
    'url': url,
    'type': type,
    if (ev.latitude != null) 'lat': ev.latitude!.toString(),
    if (ev.longitude != null) 'lng': ev.longitude!.toString(),
  };
  context
      .push('/execution/evidence/${ev.id}?${Uri(queryParameters: q).query}');
}

void _pushEvidenceById(BuildContext context, String evidenceId) {
  if (evidenceId.isEmpty) return;
  final q = Uri(queryParameters: {
    'url': '',
    'type': 'image/jpeg',
  }).query;
  context.push('/execution/evidence/$evidenceId?$q');
}

class _CompactEventTile extends StatelessWidget {
  const _CompactEventTile({
    required this.event,
    required this.timeLabel,
    required this.onEvidence,
    required this.onEvidenceId,
    required this.onPhase,
  });

  final TimelineEvent event;
  final String timeLabel;
  final void Function(TimelineEvent) onEvidence;
  final void Function(String evidenceId) onEvidenceId;
  final void Function(String phaseId) onPhase;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final title = _typeTitle(l, event.type);
    final phaseLine =
        l.phaseOrderAndName(event.phase.order, event.phase.name);
    final voiceUrl = event.metadata['voiceUrl'] as String?;

    VoidCallback? onTap;
    switch (event.type) {
      case 'evidence_uploaded':
        onTap = event.evidence != null ? () => onEvidence(event) : null;
        break;
      case 'worker_comment':
        final id = event.metadata['evidenceId'] as String?;
        onTap =
            id != null && id.isNotEmpty ? () => onEvidenceId(id) : null;
        break;
      case 'phase_started':
      case 'phase_validated':
      case 'phase_rejected':
        onTap = () => onPhase(event.phase.id);
        break;
      default:
        onTap = null;
    }

    Widget? thumb;
    if (event.type == 'evidence_uploaded' && event.evidence != null) {
      final ev = event.evidence!;
      final mime = event.mimeType ?? 'image/jpeg';
      final resolved = ApiEndpoints.resolvePublicMediaUrl(ev.fileUrl);
      thumb = ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 40,
          height: 40,
          child: _isVideoMime(mime)
              ? Container(
                  color: AppColors.surface2,
                  child: const Icon(
                    LucideIcons.video,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                )
              : resolved.trim().isEmpty
                  ? Container(
                      color: AppColors.surface2,
                      child: const Icon(
                        LucideIcons.image,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: resolved,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AppColors.surface2,
                        child: const Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surface2,
                        child: const Icon(
                          LucideIcons.image,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _typeIcon(event.type),
                size: 18,
                color: AppColors.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phaseLine,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontFamily: 'Inter',
                      ),
                    ),
                    if (event.type == 'worker_comment' &&
                        event.comment != null &&
                        event.comment!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        event.comment!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                    if (event.type == 'worker_comment' &&
                        voiceUrl != null &&
                        voiceUrl.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Icon(
                        LucideIcons.mic,
                        size: 12,
                        color: AppColors.accent.withValues(alpha: 0.9),
                      ),
                    ],
                    if (event.type == 'payment_released') ...[
                      const SizedBox(height: 4),
                      Text(
                        _paymentCaption(l, event.metadata),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    timeLabel,
                    style: const TextStyle(
                      color: AppColors.textDisabled,
                      fontSize: 10,
                      fontFamily: 'Inter',
                    ),
                  ),
                  if (thumb != null) ...[
                    const SizedBox(height: 6),
                    thumb,
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _paymentCaption(AppLocalizations l, Map<String, dynamic> meta) {
  final raw = meta['amount'];
  if (raw == null) return '';
  final s = raw is num ? raw.toStringAsFixed(2) : raw.toString();
  return l.jobTimelinePaymentAmount(s);
}
