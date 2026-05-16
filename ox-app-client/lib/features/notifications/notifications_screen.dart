import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/router/notification_route_helper.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import 'notifications_provider.dart';
import '../../l10n/app_localizations.dart';

// Resolves a notification's display title using its type + metadata,
// falling back to the raw title stored in the database.
String _resolveTitle(AppLocalizations l, NotificationItem n) {
  final v = n.metadata?['variant'] as String? ?? 'client';

  switch (n.type) {
    case 'user_welcome':
      return l.notifUserWelcomeTitle;
    case 'project_created':
      return v == 'admin' ? l.notifProjectCreatedAdminTitle : l.notifProjectCreatedClientTitle;
    case 'project_in_validation':
      return l.notifProjectInValidationTitle;
    case 'invite_redeemed':
      return v == 'admin'
          ? l.notifInviteRedeemedAdminTitle
          : l.notifInviteRedeemedClientTitle;
    case 'project_matched':
      return l.notifProjectMatchedTitle;
    case 'project_activated':
      return l.notifProjectActivatedTitle;
    case 'project_closing':
      return l.notifProjectClosingTitle;
    case 'project_closed':
      return l.notifProjectClosedTitle;
    case 'project_rejected':
      return l.notifProjectRejectedTitle;
    case 'phase_started':
      return l.notifPhaseStartedTitle;
    case 'phase_evidence_uploaded':
      return v == 'admin' ? l.notifPhaseEvidenceUploadedAdminTitle : l.notifPhaseEvidenceUploadedClientTitle;
    case 'phase_under_review':
      return l.notifPhaseUnderReviewTitle;
    case 'phase_validated':
      return v == 'worker' ? l.notifPhaseValidatedWorkerTitle : l.notifPhaseValidatedClientTitle;
    case 'phase_rejected':
      return v == 'worker' ? l.notifPhaseRejectedWorkerTitle : l.notifPhaseRejectedClientTitle;
    case 'contract_created':
      return l.notifContractCreatedTitle;
    case 'worker_invited':
      return l.notifWorkerInvitedTitle;
    case 'worker_assigned':
      return l.notifWorkerAssignedTitle;
    case 'contract_signed':
      return v == 'worker' ? l.notifContractSignedWorkerTitle : l.notifContractSignedClientTitle;
    case 'escrow_held':
      return l.notifEscrowHeldTitle;
    case 'payment_transferred':
      return v == 'admin' ? l.notifPaymentTransferredAdminTitle : l.notifPaymentTransferredWorkerTitle;
    case 'escrow_released':
      return v == 'worker' ? l.notifEscrowReleasedWorkerTitle : l.notifEscrowReleasedClientTitle;
    case 'payment_failed':
      return l.notifPaymentFailedTitle;
    case 'worker_rated':
      return l.notifWorkerRatedTitle;
    default:
      return n.title;
  }
}

// Resolves a notification's display body using its type + metadata,
// falling back to the raw body stored in the database.
String _resolveBody(AppLocalizations l, NotificationItem n) {
  final m = n.metadata;

  if (n.type == 'invite_redeemed') {
    final v = m?['variant'] as String? ?? 'client';
    final p = m?['projectTitle'] as String? ?? '';
    final cn = (m?['clientName'] as String?) ?? '';
    return v == 'admin'
        ? l.notifInviteRedeemedAdminBody(cn, p)
        : l.notifInviteRedeemedClientBody(p);
  }
  if (n.type == 'project_in_validation') {
    final p = m?['projectTitle'] as String? ?? '';
    return l.notifProjectInValidationBody(p);
  }

  if (m == null) return n.body;

  final v = m['variant'] as String? ?? 'client';
  final p = m['projectTitle'] as String? ?? '';
  final ph = m['phaseName'] as String? ?? '';
  final wn = m['workerName'] as String? ?? '';
  final amt = (m['amount'] ?? '').toString();
  final score = (m['score'] ?? '').toString();

  switch (n.type) {
    case 'user_welcome':
      return l.notifUserWelcomeBody;
    case 'project_created':
      return v == 'admin' ? l.notifProjectCreatedAdminBody(p) : l.notifProjectCreatedClientBody(p);
    case 'project_matched':
      return l.notifProjectMatchedBody(p);
    case 'project_activated':
      return l.notifProjectActivatedBody(p);
    case 'project_closing':
      return l.notifProjectClosingBody(p);
    case 'project_closed':
      return l.notifProjectClosedBody(p);
    case 'project_rejected':
      return l.notifProjectRejectedBody(p);
    case 'phase_started':
      return l.notifPhaseStartedBody(ph, p);
    case 'phase_evidence_uploaded':
      return v == 'admin'
          ? l.notifPhaseEvidenceUploadedAdminBody(wn, ph, p)
          : l.notifPhaseEvidenceUploadedClientBody(wn, ph, p);
    case 'phase_under_review':
      return l.notifPhaseUnderReviewBody(ph, p);
    case 'phase_validated':
      return v == 'worker'
          ? l.notifPhaseValidatedWorkerBody(ph, p)
          : l.notifPhaseValidatedClientBody(ph, p);
    case 'phase_rejected':
      return v == 'worker'
          ? l.notifPhaseRejectedWorkerBody(ph, p)
          : l.notifPhaseRejectedClientBody(ph, p);
    case 'contract_created':
      return l.notifContractCreatedBody(p);
    case 'worker_invited':
      return l.notifWorkerInvitedBody(p);
    case 'worker_assigned':
      return l.notifWorkerAssignedBody(p);
    case 'contract_signed':
      return v == 'worker' ? l.notifContractSignedWorkerBody(p) : l.notifContractSignedClientBody(p);
    case 'escrow_held':
      return l.notifEscrowHeldBody(p);
    case 'payment_transferred':
      return v == 'admin'
          ? l.notifPaymentTransferredAdminBody(p)
          : l.notifPaymentTransferredWorkerBody(amt, p);
    case 'escrow_released':
      return v == 'worker' ? l.notifEscrowReleasedWorkerBody(p) : l.notifEscrowReleasedClientBody(p);
    case 'payment_failed':
      return l.notifPaymentFailedBody(p);
    case 'worker_rated':
      return l.notifWorkerRatedBody(score, p);
    default:
      return n.body;
  }
}

IconData _notificationIcon(String type) {
  switch (type) {
    case 'user_welcome':
      return LucideIcons.sparkles;
    case 'project_created':
      return LucideIcons.folderPlus;
    case 'project_in_validation':
      return LucideIcons.clock;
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

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  static String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {
      return iso;
    }
  }

  void _openFromNotification(
    BuildContext context,
    WidgetRef ref,
    NotificationItem n,
  ) {
    final id = n.entityId;
    if (id == null || id.isEmpty) return;

    final router = GoRouter.of(context);
    final projectIdFromMeta = n.metadata?['projectId'] as String?;
    final paymentQuery = (projectIdFromMeta != null && projectIdFromMeta.isNotEmpty)
        ? '?projectId=${Uri.encodeQueryComponent(projectIdFromMeta)}'
        : '';

    switch (n.entityType) {
      case 'project':
        goThenPushDetail(router, basePath: '/home', detailPath: '/projects/$id');
        break;
      case 'phase':
        goThenPushDetail(router, basePath: '/home', detailPath: '/phases/$id');
        break;
      case 'contract':
      case 'escrow':
        goThenPushDetail(router, basePath: '/home', detailPath: '/payments/$id$paymentQuery');
        break;
      default:
        break;
    }
    if (n.isUnread) {
      markNotificationRead(ref, n.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final async = ref.watch(notificationsListProvider);

    return Scaffold(
      appBar: OxAppBar(
        title: l.notificationsTitle,
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.textPrimary),
            onPressed: () async {
              await markAllNotificationsRead(ref);
            },
            child: Text(
              l.notificationsMarkAllRead,
              style: const TextStyle(fontFamily: 'Inter'),
            ),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              '${l.notificationsLoadError}: $e',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.bellOff, size: 48, color: colors.textSecondary),
                  const SizedBox(height: 16),
                  Text(
                    l.notificationsEmpty,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 16,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsListProvider);
              ref.invalidate(unreadNotificationsCountProvider);
              await ref.read(notificationsListProvider.future);
            },
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final n = items[index];
                final title = _resolveTitle(l, n);
                final body = _resolveBody(l, n);
                return GestureDetector(
                  onTap: () => _openFromNotification(context, ref, n),
                  child: Container(
                    decoration: BoxDecoration(
                      color: n.isUnread ? colors.bgElevated : Colors.transparent,
                      border: Border(
                        bottom: BorderSide(color: colors.borderDefault, width: 0.5),
                      ),
                    ),
                    child: ClipRect(
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [colors.primaryMid, colors.primaryBlue],
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    _notificationIcon(n.type),
                                    color: Colors.white,
                                    size: 16,
                                  ),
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
                                                color: colors.textPrimary,
                                                fontSize: 14,
                                                fontWeight: n.isUnread
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                fontFamily: 'Inter',
                                                height: 1.3,
                                              ),
                                            ),
                                          ),
                                          if (n.isUnread) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: colors.primaryBlue,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        body,
                                        style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 13,
                                          fontFamily: 'Inter',
                                          height: 1.4,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _formatTime(n.createdAt),
                                        style: TextStyle(
                                          color: colors.textMuted,
                                          fontSize: 11,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (n.isUnread)
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 2,
                                color: colors.primaryBlue,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
