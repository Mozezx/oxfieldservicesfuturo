import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../l10n/app_localizations.dart';
import '../connectivity/connectivity_provider.dart';
import '../sync/evidence_sync.dart';
import '../theme/app_colors.dart';

/// Slim global strip shown above the active screen whenever connectivity
/// drops or there are queued actions waiting to sync.
///
/// Mounted via `MaterialApp.router`'s `builder` so it reaches every page.
class OxOfflineBanner extends ConsumerWidget {
  const OxOfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityProvider).maybeWhen(
          data: (v) => v,
          orElse: () => true,
        );
    final outboxAsync = ref.watch(globalOutboxStatusProvider);
    final aggregate = outboxAsync.valueOrNull;
    final pending = aggregate?.pendingCount ?? 0;
    final inProgress = aggregate?.inProgressCount ?? 0;
    final failed = aggregate?.failedCount ?? 0;

    // Global banner is for connectivity and active sync activity.
    // Permanent failures are visible in /sync tray, but should not pin a
    // red bar forever on every screen after one bad attempt.
    final showBanner = !online || pending + inProgress > 0;
    if (!showBanner) return child;

    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SafeArea(
            bottom: false,
            child: _BannerStrip(
              online: online,
              pending: pending + inProgress,
              failed: failed,
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _BannerStrip extends StatelessWidget {
  const _BannerStrip({
    required this.online,
    required this.pending,
    required this.failed,
  });

  final bool online;
  final int pending;
  final int failed;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isError = !online || failed > 0;
    final color = isError ? AppColors.error : AppColors.warning;
    final icon = !online ? LucideIcons.wifiOff : LucideIcons.refreshCcw;

    final parts = <String>[];
    if (!online) parts.add(t.offlineBanner);
    if (pending > 0) parts.add(t.pendingActions(pending));
    if (failed > 0) parts.add(t.failedActions(failed));
    final label = parts.join(' · ');

    return InkWell(
      onTap: () => context.push('/sync'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: color.withValues(alpha: 0.92),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
