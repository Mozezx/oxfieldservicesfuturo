import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'reviews_provider.dart';

class PendingReviewsTab extends ConsumerWidget {
  const PendingReviewsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final reviewsAsync = ref.watch(pendingReviewsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.pendingReviews),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: () => ref.invalidate(pendingReviewsProvider),
          ),
        ],
      ),
      body: reviewsAsync.when(
        loading: () => _buildSkeletons(),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(LucideIcons.alertCircle,
                  size: 40, color: AppColors.error),
              const SizedBox(height: 12),
              Text(e.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(pendingReviewsProvider),
                child: Text(t.retry),
              ),
            ],
          ),
        ),
        data: (phases) {
          if (phases.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.clipboardCheck,
                      size: 56, color: AppColors.success),
                  const SizedBox(height: 16),
                  Text(
                    t.noReviewsWaiting,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => ref.invalidate(pendingReviewsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: phases.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _ReviewCard(
                phase: phases[i],
                onTap: () => context.go('/reviews/${phases[i].id}'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSkeletons() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: AppColors.surface2,
        highlightColor: AppColors.surface3,
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.phase, required this.onTap});

  final PendingReviewPhase phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final thumbUrl = phase.thumbnailUrl.isNotEmpty
        ? ApiEndpoints.resolvePublicMediaUrl(phase.thumbnailUrl)
        : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              child: thumbUrl != null
                  ? CachedNetworkImage(
                      imageUrl: thumbUrl,
                      width: 90,
                      height: 110,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 90,
                        color: AppColors.surface2,
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: 90,
                        color: AppColors.surface2,
                        child: const Icon(LucideIcons.image,
                            color: AppColors.textDisabled),
                      ),
                    )
                  : Container(
                      width: 90,
                      height: 110,
                      color: AppColors.surface2,
                      child: const Icon(LucideIcons.image,
                          color: AppColors.textDisabled),
                    ),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      phase.project.title,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontFamily: 'Inter',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Fase ${phase.order}: ${phase.name}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    if (phase.assignedWorker?.name != null) ...[
                      Row(
                        children: [
                          const Icon(LucideIcons.hardHat,
                              size: 12, color: AppColors.textTertiary),
                          const SizedBox(width: 4),
                          Text(
                            phase.assignedWorker!.name!,
                            style: const TextStyle(
                              color: AppColors.textTertiary,
                              fontSize: 12,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                    Row(
                      children: [
                        const Icon(LucideIcons.image,
                            size: 12, color: AppColors.textTertiary),
                        const SizedBox(width: 4),
                        Text(
                          t.evidences(phase.evidences.length),
                          style: const TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(LucideIcons.chevronRight,
                  size: 18, color: AppColors.textDisabled),
            ),
          ],
        ),
      ),
    );
  }
}
