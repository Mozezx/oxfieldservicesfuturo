import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../recent_work_images_provider.dart';

String _activityRelativeLabel(BuildContext context, DateTime then) {
  final l = AppLocalizations.of(context)!;
  final now = DateTime.now();
  final d = now.difference(then);
  if (d.inSeconds < 60) return l.activityRelativeNow;
  if (d.inMinutes < 60) {
    return l.activityRelativeMinutesAgo(d.inMinutes);
  }
  if (d.inHours < 24) return l.activityRelativeHoursAgo(d.inHours);
  if (d.inDays < 7) return l.activityRelativeDaysShort(d.inDays);
  return DateFormat.yMMMd(Localizations.localeOf(context).toString())
      .format(then);
}

void _openRecentWorkImage(BuildContext context, RecentWorkImageItem item) {
  final q = <String, String>{
    'url': item.url,
    'type': item.type,
    'projectId': item.projectId,
  };
  context.push(
    Uri(path: '/evidence/${item.id}', queryParameters: q).toString(),
  );
}

class RecentActivityPhotosSection extends ConsumerWidget {
  const RecentActivityPhotosSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final imagesAsync = ref.watch(recentWorkImagesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.projectsRecentActivityTitle,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/notifications'),
              child: Text(
                l.projectsActivitySeeAll,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        imagesAsync.when(
          loading: () => const _RecentActivitySkeleton(),
          error: (_, __) => const SizedBox.shrink(),
          data: (items) {
            if (items.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Text(
                  l.projectsRecentPhotosEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontFamily: 'Inter',
                  ),
                ),
              );
            }
            return SizedBox(
              height: 148,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final item = items[i];
                  final when = item.uploadedAt;
                  final name = (item.uploaderName != null &&
                          item.uploaderName!.trim().isNotEmpty)
                      ? item.uploaderName!.trim()
                      : l.projectsActivityUploaderFallback;
                  return _RecentImageTile(
                    imageUrl: item.url,
                    relativeLabel: _activityRelativeLabel(context, when),
                    uploaderName: name,
                    onTap: () => _openRecentWorkImage(context, item),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _RecentImageTile extends StatelessWidget {
  const _RecentImageTile({
    required this.imageUrl,
    required this.relativeLabel,
    required this.uploaderName,
    required this.onTap,
  });

  final String imageUrl;
  final String relativeLabel;
  final String uploaderName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 104,
                    height: 104,
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AppColors.surface2,
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surface2,
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.imageOff,
                          color: AppColors.textDisabled,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      relativeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              uploaderName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivitySkeleton extends StatelessWidget {
  const _RecentActivitySkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface2,
      highlightColor: AppColors.surface,
      child: SizedBox(
        height: 148,
        child: Row(
          children: List.generate(
            4,
            (i) => Padding(
              padding: EdgeInsets.only(right: i < 3 ? 12 : 0),
              child: Column(
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 72,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
