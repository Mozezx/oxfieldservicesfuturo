import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_button.dart';
import '../../l10n/app_localizations.dart';
import '../phases/evidence_media.dart';
import '../phases/phase_provider.dart';
import 'project_timeline_models.dart';
import 'project_timeline_provider.dart';

const _kTimelineTypes = <String>[
  'phase_started',
  'evidence_uploaded',
  'phase_validated',
  'phase_rejected',
  'payment_released',
  'worker_comment',
];

String _timelineTypeTitle(AppLocalizations l, String type) {
  switch (type) {
    case 'evidence_uploaded':
      return l.projectTimelineTypeEvidenceUploaded;
    case 'worker_comment':
      return l.projectTimelineTypeWorkerComment;
    case 'phase_started':
      return l.projectTimelineTypePhaseStarted;
    case 'phase_validated':
      return l.projectTimelineTypePhaseValidated;
    case 'phase_rejected':
      return l.projectTimelineTypePhaseRejected;
    case 'payment_released':
      return l.projectTimelineTypePaymentReleased;
    default:
      return type;
  }
}

IconData _timelineIcon(String type) {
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

class ProjectTimelineSection extends ConsumerWidget {
  const ProjectTimelineSection({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final async = ref.watch(projectTimelineProvider(projectId));
    final fmt = DateFormat('dd/MM/yyyy HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.projectTimelineSection,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
            ),
            IconButton(
              tooltip: l.projectTimelineFilter,
              onPressed: () => _openFilter(context, ref, projectId),
              icon: const Icon(LucideIcons.listFilter,
                  color: AppColors.textSecondary, size: 22),
            ),
          ],
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
          ),
          error: (e, _) => Text(
            '$e',
            style: const TextStyle(color: AppColors.error, fontSize: 13),
          ),
          data: (data) {
            if (data.events.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l.projectTimelineEmpty,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontFamily: 'Inter',
                  ),
                ),
              );
            }

            return Column(
              children: [
                for (final e in data.events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TimelineEventCard(
                      event: e,
                      timeLabel: fmt.format(e.timestamp),
                      onOpenEvidence: (ev) => _pushEvidence(context, ev),
                      onOpenEvidenceId: (id) => _pushEvidenceById(context, id),
                      onOpenPhase: (phaseId) => context.push('/phases/$phaseId'),
                    ),
                  ),
                if (data.nextCursor != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Center(
                      child: data.loadingMore
                          ? const SizedBox(
                              height: 36,
                              width: 36,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accent,
                              ),
                            )
                          : TextButton(
                              onPressed: () => ref
                                  .read(projectTimelineProvider(projectId)
                                      .notifier)
                                  .loadMore(),
                              child: Text(
                                l.projectTimelineLoadMore,
                                style: const TextStyle(
                                  color: AppColors.accent,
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
    BuildContext context, WidgetRef ref, String projectId) async {
  final l = AppLocalizations.of(context)!;
  final initial =
      ref.read(projectTimelineProvider(projectId)).valueOrNull?.activeTypes ??
          {};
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
                      l.projectTimelineFilterTitle,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.projectTimelineFilterHint,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final t in _kTimelineTypes)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _timelineTypeTitle(l, t),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontFamily: 'Inter',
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
                    const SizedBox(height: 16),
                    OxButton(
                      label: l.projectTimelineApply,
                      icon: LucideIcons.check,
                      onPressed: () async {
                        await ref
                            .read(projectTimelineProvider(projectId).notifier)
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
  context.push('/evidence/${ev.id}?${Uri(queryParameters: q).query}');
}

void _pushEvidenceById(BuildContext context, String evidenceId) {
  if (evidenceId.isEmpty) return;
  final q = Uri(queryParameters: {
    'url': '',
    'type': 'image/jpeg',
  }).query;
  context.push('/evidence/$evidenceId?$q');
}

class _TimelineEventCard extends StatelessWidget {
  const _TimelineEventCard({
    required this.event,
    required this.timeLabel,
    required this.onOpenEvidence,
    required this.onOpenEvidenceId,
    required this.onOpenPhase,
  });

  final TimelineEvent event;
  final String timeLabel;
  final void Function(TimelineEvent) onOpenEvidence;
  final void Function(String evidenceId) onOpenEvidenceId;
  final void Function(String phaseId) onOpenPhase;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final title = _timelineTypeTitle(l, event.type);
    final subtitle = l.projectTimelineEventPhase(event.phase.name);
    final voiceUrl = event.metadata['voiceUrl'] as String?;

    VoidCallback? onTap;
    switch (event.type) {
      case 'evidence_uploaded':
        onTap = event.evidence != null
            ? () => onOpenEvidence(event)
            : null;
        break;
      case 'worker_comment':
        final id = event.metadata['evidenceId'] as String?;
        onTap =
            id != null && id.isNotEmpty ? () => onOpenEvidenceId(id) : null;
        break;
      case 'phase_started':
      case 'phase_validated':
      case 'phase_rejected':
        onTap = () => onOpenPhase(event.phase.id);
        break;
      default:
        onTap = null;
    }

    Widget? trailingThumb;
    if (event.type == 'evidence_uploaded' && event.evidence != null) {
      final ev = event.evidence!;
      trailingThumb = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 52,
          height: 52,
          child: EvidenceThumbnail(
            evidence: EvidenceModel(
              id: ev.id,
              url: ApiEndpoints.resolvePublicMediaUrl(ev.fileUrl),
              type: event.mimeType ?? 'image/jpeg',
              latitude: ev.latitude,
              longitude: ev.longitude,
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 4, color: AppColors.accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _timelineIcon(event.type),
                        color: AppColors.accent,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeLabel,
                              style: const TextStyle(
                                color: AppColors.textDisabled,
                                fontSize: 11,
                                fontFamily: 'Inter',
                              ),
                            ),
                            if (event.type == 'worker_comment' &&
                                event.comment != null &&
                                event.comment!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                event.comment!.trim(),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ],
                            if (event.type == 'worker_comment' &&
                                voiceUrl != null &&
                                voiceUrl.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(LucideIcons.mic,
                                      size: 14, color: AppColors.accent),
                                  const SizedBox(width: 6),
                                  Text(
                                    l.projectTimelineTypeWorkerComment,
                                    style: const TextStyle(
                                      color: AppColors.accent,
                                      fontSize: 12,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (event.type == 'payment_released') ...[
                              const SizedBox(height: 8),
                              Text(
                                _paymentCaption(l, event.metadata),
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
                      if (trailingThumb != null) ...[
                        const SizedBox(width: 10),
                        trailingThumb,
                      ],
                    ],
                  ),
                ),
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
  return l.projectTimelinePaymentAmount(s);
}
