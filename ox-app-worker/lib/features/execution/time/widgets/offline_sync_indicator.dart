import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../../../core/sync/time_events_sync.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../l10n/app_localizations.dart';

/// Small live counter wired to [TimeEventsSync.pendingCount]. Polls every
/// 4 seconds (the queue itself doesn't expose a stream) and also refreshes
/// whenever a sync event fires, so the chip updates near-instantly once a
/// row is dequeued. When the queue is empty the indicator collapses — there's
/// nothing useful to surface to the worker at that point.
class OfflineSyncIndicator extends ConsumerStatefulWidget {
  const OfflineSyncIndicator({super.key});

  @override
  ConsumerState<OfflineSyncIndicator> createState() =>
      _OfflineSyncIndicatorState();
}

class _OfflineSyncIndicatorState extends ConsumerState<OfflineSyncIndicator> {
  int _pending = 0;
  Timer? _timer;
  StreamSubscription<TimeEventsSyncEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
    _sub = ref.read(timeEventsSyncProvider).events.listen((_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final n = await ref.read(timeEventsSyncProvider).pendingCount();
    if (!mounted) return;
    if (n != _pending) setState(() => _pending = n);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    if (_pending == 0) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.32),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.cloudUpload,
              size: 12, color: AppColors.warning),
          const SizedBox(width: 6),
          Text(
            t.timerOfflineQueued(_pending),
            style: TextStyle(
              color: ox.textStrong,
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
