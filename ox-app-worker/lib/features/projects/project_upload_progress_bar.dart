import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/sync/evidence_sync.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../execution/execution_provider.dart';

/// Sticky bar under the project [AppBar] while evidences / documents are uploading.
class ProjectUploadProgressBar extends ConsumerWidget {
  const ProjectUploadProgressBar({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final statusAsync = ref.watch(projectOutboxStatusProvider(projectId));
    return statusAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (s) {
        if (!s.showBar) return const SizedBox.shrink();
        final sync = ref.read(evidenceSyncServiceProvider);

        final String title;
        if (s.activeCount > 0) {
          final total = s.progressTotal;
          final done = s.progressDone;
          if (total != null && done != null && total > 0) {
            title = t.projectUploadInProgress(done, total);
          } else {
            title = t.projectUploadBackground;
          }
        } else if (s.failedCount > 0) {
          title = t.projectUploadFailed(s.failedCount);
        } else {
          title = t.projectUploadBackground;
        }

        return Material(
          color: AppColors.primaryLight,
          child: InkWell(
            onTap: s.failedCount > 0
                ? () {
                    unawaited(sync.flushQueue());
                  }
                : null,
            child: SizedBox(
              height: 40,
              width: double.infinity,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (s.activeCount > 0)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: s.progressValue != null
                            ? LinearProgressIndicator(
                                value: s.progressValue,
                                minHeight: 4,
                                backgroundColor: AppColors.divider,
                                color: AppColors.primary,
                              )
                            : LinearProgressIndicator(
                                minHeight: 4,
                                backgroundColor: AppColors.divider,
                                color: AppColors.primary,
                              ),
                      ),
                    if (s.activeCount > 0) const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                        if (s.failedCount > 0 && s.activeCount > 0) ...[
                          Icon(
                            LucideIcons.circleAlert,
                            size: 14,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t.projectUploadFailed(s.failedCount),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
