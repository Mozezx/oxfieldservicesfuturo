import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/router/notification_route_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_loading.dart';
import '../../l10n/app_localizations.dart';
import 'notifications_provider.dart';

const _kUnreadDotColor = Color(0xFF42A5F5);

// ── Icon & color by notification type ──────────────────────────────────────

IconData _notificationIcon(String type) {
  switch (type) {
    case 'user_welcome':
      return LucideIcons.sparkles;
    case 'project_created':
      return LucideIcons.folderPlus;
    case 'invite_redeemed':
      return LucideIcons.link;
    case 'project_matched':
      return LucideIcons.userCheck;
    case 'project_activated':
      return LucideIcons.zap;
    case 'project_closing':
      return LucideIcons.doorOpen;
    case 'project_closed':
      return LucideIcons.checkCheck;
    case 'project_rejected':
      return LucideIcons.xCircle;
    case 'phase_started':
      return LucideIcons.play;
    case 'phase_evidence_uploaded':
      return LucideIcons.upload;
    case 'phase_under_review':
      return LucideIcons.searchCheck;
    case 'phase_validated':
      return LucideIcons.checkCircle2;
    case 'phase_rejected':
      return LucideIcons.xCircle;
    case 'contract_created':
      return LucideIcons.fileText;
    case 'worker_invited':
      return LucideIcons.mail;
    case 'worker_assigned':
      return LucideIcons.userPlus;
    case 'contract_signed':
      return LucideIcons.filePen;
    case 'escrow_held':
      return LucideIcons.lock;
    case 'payment_transferred':
      return LucideIcons.banknote;
    case 'escrow_released':
      return LucideIcons.unlock;
    case 'payment_failed':
      return LucideIcons.circleAlert;
    case 'worker_rated':
      return LucideIcons.star;
    default:
      return LucideIcons.bell;
  }
}

Color _notificationColor(String type) {
  if (type.startsWith('payment') || type.startsWith('escrow') || type.startsWith('contract')) {
    return AppColors.success;
  }
  if (type.startsWith('phase')) {
    return AppColors.primary;
  }
  if (type == 'project_rejected' || type == 'phase_rejected' || type == 'payment_failed') {
    return AppColors.error;
  }
  if (type == 'worker_rated') return AppColors.warning;
  return AppColors.primary;
}

// ── Localised strings ───────────────────────────────────────────────────────

String _resolveTitle(AppLocalizations l, NotificationItem n) {
  final variant = n.metadata?['variant'] as String?;
  switch (n.type) {
    case 'user_welcome':
      return l.notifUserWelcomeTitle;
    case 'worker_invited':
      return l.notifWorkerInvitedTitle;
    case 'worker_assigned':
      return l.notifWorkerAssignedTitle;
    case 'contract_created':
      return l.notifContractCreatedTitle;
    case 'contract_signed':
      if (variant == 'worker') return l.notifContractSignedWorkerTitle;
      if (variant == 'admin') return l.notifContractSignedAdminTitle;
      return l.notifContractSignedClientTitle;
    case 'escrow_held':
      return l.notifEscrowHeldTitle;
    case 'project_activated':
      return l.notifProjectActivatedTitle;
    case 'project_matched':
      return l.notifProjectMatchedTitle;
    case 'project_closing':
      return l.notifProjectClosingTitle;
    case 'project_rejected':
      return l.notifProjectRejectedTitle;
    case 'project_created':
      if (variant == 'admin') return l.notifProjectCreatedAdminTitle;
      return l.notifProjectCreatedClientTitle;
    case 'phase_started':
      return l.notifPhaseStartedTitle;
    case 'phase_evidence_uploaded':
      if (variant == 'admin') return l.notifPhaseEvidenceUploadedAdminTitle;
      return l.notifPhaseEvidenceUploadedClientTitle;
    case 'phase_under_review':
      return l.notifPhaseUnderReviewClientTitle;
    case 'phase_validated':
      if (variant == 'worker') return l.notifPhaseValidatedWorkerTitle;
      return l.notifPhaseValidatedClientTitle;
    case 'phase_rejected':
      if (variant == 'worker') return l.notifPhaseRejectedWorkerTitle;
      return l.notifPhaseRejectedClientTitle;
    case 'payment_transferred':
      if (variant == 'admin') return l.notifPaymentTransferredAdminTitle;
      return l.notifPaymentTransferredWorkerTitle;
    case 'payment_failed':
      if (variant == 'admin') return l.notifPaymentFailedAdminTitle;
      return l.notifPaymentFailedTitle;
    case 'escrow_released':
      if (variant == 'worker') return l.notifEscrowReleasedWorkerTitle;
      return l.notifEscrowReleasedClientTitle;
    case 'project_closed':
      return l.notifProjectClosedTitle;
    case 'worker_rated':
      return l.notifWorkerRatedTitle;
    default:
      return n.title;
  }
}

String _resolveBody(AppLocalizations l, NotificationItem n) {
  final m = n.metadata;
  final variant = m?['variant'] as String?;
  final p = m?['projectTitle'] as String? ?? '';
  final ph = m?['phaseName'] as String? ?? '';
  final wn = m?['workerName'] as String? ?? '';
  final amt = (m?['amount'] ?? '').toString();
  final score = (m?['score'] ?? '').toString();

  switch (n.type) {
    case 'user_welcome':
      return l.notifUserWelcomeBody;
    case 'worker_invited':
      return l.notifWorkerInvitedBody(p);
    case 'worker_assigned':
      return l.notifWorkerAssignedBody(p);
    case 'contract_created':
      return l.notifContractCreatedBody(p);
    case 'contract_signed':
      if (variant == 'worker') return l.notifContractSignedWorkerBody(p);
      if (variant == 'admin') return l.notifContractSignedAdminBody(p);
      return l.notifContractSignedClientBody(p);
    case 'escrow_held':
      return l.notifEscrowHeldBody(p);
    case 'project_activated':
      return l.notifProjectActivatedBody(p);
    case 'project_matched':
      return l.notifProjectMatchedBody(p);
    case 'project_closing':
      return l.notifProjectClosingBody(p);
    case 'project_rejected':
      return l.notifProjectRejectedBody(p);
    case 'project_created':
      if (variant == 'admin') return l.notifProjectCreatedAdminBody(p);
      return l.notifProjectCreatedClientBody(p);
    case 'phase_started':
      return l.notifPhaseStartedBody(ph, p);
    case 'phase_evidence_uploaded':
      if (variant == 'admin') return l.notifPhaseEvidenceUploadedAdminBody(wn, p, ph);
      return l.notifPhaseEvidenceUploadedClientBody(wn, ph, p);
    case 'phase_under_review':
      return l.notifPhaseUnderReviewClientBody(ph, p);
    case 'phase_validated':
      if (variant == 'worker') return l.notifPhaseValidatedWorkerBody(ph, p);
      return l.notifPhaseValidatedClientBody(ph, p);
    case 'phase_rejected':
      if (variant == 'worker') return l.notifPhaseRejectedWorkerBody(ph, p);
      return l.notifPhaseRejectedClientBody(ph, p);
    case 'payment_transferred':
      if (variant == 'admin') return l.notifPaymentTransferredAdminBody(p);
      return l.notifPaymentTransferredWorkerBody(amt, p);
    case 'payment_failed':
      if (variant == 'admin') return l.notifPaymentFailedAdminBody(p);
      return l.notifPaymentFailedBody(p);
    case 'escrow_released':
      if (variant == 'worker') return l.notifEscrowReleasedWorkerBody(p);
      return l.notifEscrowReleasedClientBody(p);
    case 'project_closed':
      return l.notifProjectClosedBody(p);
    case 'worker_rated':
      return l.notifWorkerRatedBody(score, p);
    default:
      return n.body;
  }
}

// ── Date grouping helpers ────────────────────────────────────────────────────

String _dateGroupKey(String iso) {
  try {
    return iso.substring(0, 10); // YYYY-MM-DD
  } catch (_) {
    return iso;
  }
}

String _dateGroupLabel(BuildContext context, String key) {
  try {
    final dt = DateTime.parse(key);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hoje';
    if (diff == 1) return 'Ontem';
    final locale = Localizations.localeOf(context).toString();
    return DateFormat('d MMM yyyy', locale).format(dt);
  } catch (_) {
    return key;
  }
}

// Groups items into [{key, items}] preserving order.
List<({String key, List<NotificationItem> items})> _groupByDate(
    List<NotificationItem> all) {
  final map = <String, List<NotificationItem>>{};
  final order = <String>[];
  for (final n in all) {
    final k = _dateGroupKey(n.createdAt);
    if (!map.containsKey(k)) {
      map[k] = [];
      order.add(k);
    }
    map[k]!.add(n);
  }
  return order.map((k) => (key: k, items: map[k]!)).toList();
}

// ── Screen ───────────────────────────────────────────────────────────────────

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  String _formatTime(BuildContext context, String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final locale = Localizations.localeOf(context).toString();
      return DateFormat.Hm(locale).format(dt);
    } catch (_) {
      return iso;
    }
  }

  void _openFromNotification(
    BuildContext context,
    WidgetRef ref,
    NotificationItem n,
  ) {
    final router = GoRouter.of(context);
    if (handleWorkerNotificationListTap(
      router,
      type: n.type,
      entityId: n.entityId,
      metadata: n.metadata,
    )) {
      if (n.isUnread) markNotificationRead(ref, n.id);
      return;
    }

    final id = n.entityId;
    if (id == null || id.isEmpty) return;

    switch (n.entityType) {
      case 'project':
        goThenPushDetail(router, basePath: '/home', detailPath: '/jobs/$id');
        break;
      case 'phase':
        goThenPushDetail(router, basePath: '/home', detailPath: '/execution/$id');
        break;
      case 'contract':
      case 'escrow':
        context.go('/payments');
        break;
      default:
        break;
    }
    if (n.isUnread) markNotificationRead(ref, n.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final async = ref.watch(notificationsListProvider);

    return Scaffold(
      appBar: OxAppBar(
        title: l.notificationsTitle,
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            onPressed: () async => markAllNotificationsRead(ref),
            child: Text(
              l.notificationsMarkAllRead,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13),
            ),
          ),
        ],
      ),
      body: async.when(
        loading: () => ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          itemBuilder: (_, __) => const OxListTileSkeleton(),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l.notificationsLoadErrorWithDetail(e.toString()),
              style: TextStyle(color: context.ox.textMuted),
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.bellOff,
                      size: 48, color: context.ox.textMuted),
                  const SizedBox(height: 16),
                  Text(
                    l.notificationsEmpty,
                    style: TextStyle(
                      color: context.ox.textMuted,
                      fontSize: 16,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            );
          }

          final groups = _groupByDate(items);

          // Flatten into a list of section headers + items for the ListView.
          final rows = <_Row>[];
          for (final g in groups) {
            rows.add(_RowHeader(g.key));
            for (final n in g.items) {
              rows.add(_RowItem(n));
            }
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(notificationsListProvider);
              ref.invalidate(unreadNotificationsCountProvider);
              await ref.read(notificationsListProvider.future);
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 120),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                if (row is _RowHeader) {
                  return _DateHeader(label: _dateGroupLabel(context, row.key));
                }
                final n = (row as _RowItem).item;
                final title = _resolveTitle(l, n);
                final body = _resolveBody(l, n);
                final color = _notificationColor(n.type);
                return _NotificationTile(
                  title: title,
                  body: body,
                  time: _formatTime(context, n.createdAt),
                  icon: _notificationIcon(n.type),
                  color: color,
                  isUnread: n.isUnread,
                  onTap: () => _openFromNotification(context, ref, n),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ── Row types ────────────────────────────────────────────────────────────────

sealed class _Row {}

final class _RowHeader extends _Row {
  _RowHeader(this.key);
  final String key;
}

final class _RowItem extends _Row {
  _RowItem(this.item);
  final NotificationItem item;
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: context.ox.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.title,
    required this.body,
    required this.time,
    required this.icon,
    required this.color,
    required this.isUnread,
    required this.onTap,
  });

  final String title;
  final String body;
  final String time;
  final IconData icon;
  final Color color;
  final bool isUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: isUnread
            ? AppColors.primary.withValues(alpha: 0.04)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: isUnread
                                ? FontWeight.w600
                                : FontWeight.w500,
                            fontSize: 14,
                            color: context.ox.textStrong,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        time,
                        style: TextStyle(
                          color: context.ox.textMuted,
                          fontSize: 11,
                          fontFamily: 'Inter',
                        ),
                      ),
                      if (isUnread) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: _kUnreadDotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.ox.textMuted,
                      fontFamily: 'Inter',
                      fontSize: 13,
                      height: 1.4,
                    ),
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
