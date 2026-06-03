import '../../core/widgets/ox_cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/errors/user_error_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../l10n/app_localizations.dart';
import '../execution/time/widgets/phase_timer_compact.dart';
import '../jobs/jobs_provider.dart';
import '../notifications/notifications_provider.dart';
import '../profile/profile_provider.dart';
import 'recent_work_images_provider.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workerAsync = ref.watch(workerProfileProvider);
    final jobsAsync = ref.watch(activeJobsProvider);

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(workerProfileProvider);
          await evictWorkerJobsListCaches(ref);
          ref.invalidate(workerJobsProvider);
          ref.invalidate(recentWorkImagesProvider);
          ref.invalidate(notificationsListProvider);
          ref.invalidate(unreadNotificationsCountProvider);
        },
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: _HomeHeader(workerAsync: workerAsync),
            ),

            // Quick Actions
            const SliverToBoxAdapter(child: _QuickActionsRow()),

            // Recent photo updates (all workers on shared projects)
            const SliverToBoxAdapter(
              child: _RecentActivitySection(),
            ),

            // Workspace — Jobs
            SliverToBoxAdapter(
              child: _WorkspaceSection(
                jobsAsync: jobsAsync,
                onRetry: () => ref.invalidate(workerJobsProvider),
              ),
            ),

            // Extra bottom padding for floating nav bar
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }
}

// ─── Header ─────────────────────────────────────────────────────────────────

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader({required this.workerAsync});
  final AsyncValue<WorkerProfileModel?> workerAsync;

  String _greeting(AppLocalizations t) {
    final h = DateTime.now().hour;
    if (h < 12) return t.homeGreetingMorning;
    if (h < 18) return t.homeGreetingAfternoon;
    return t.homeGreetingEvening;
  }

  String _formattedDate(BuildContext context) {
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).toString();
    return DateFormat('EEEE, d \'de\' MMMM', locale).format(now);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final name = workerAsync.maybeWhen(
      data: (w) => w?.name?.split(' ').first ?? t.defaultWorkerName,
      orElse: () => t.defaultWorkerName,
    );
    final unreadAsync = ref.watch(unreadNotificationsCountProvider);
    final unread = unreadAsync.valueOrNull ?? 0;

    return Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 20,
        right: 20,
        bottom: 4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formattedDate(context),
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_greeting(t)}, $name',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            children: [
              // Notification bell with badge
              _NotificationBell(
                count: unread,
                onTap: () => context.push('/notifications'),
              ),
              const SizedBox(width: 8),
              // Sync icon
              GestureDetector(
                onTap: () => context.push('/sync'),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.arrowUpFromLine,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.bell,
              size: 20,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          if (count > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  count > 9 ? '9+' : '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Quick Actions ───────────────────────────────────────────────────────────

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final actions = [
      (LucideIcons.wrench, t.navTools, () => context.go('/tools')),
      (LucideIcons.mapPin, t.homeQuickActionMap, () => context.push('/worker-map')),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: actions.map((a) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: a == actions.last ? 0 : 10),
              child: _QuickActionTile(icon: a.$1, label: a.$2, onTap: a.$3),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          // surface2 é um nível acima do scaffold/surface no dark — dá destaque
          // visível sem virar tema claro. No light permanece quase branco.
          color: ox.surface2,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.30),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: ox.textStrong,
                fontFamily: 'Inter',
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Recent images (replaces notification list in this section) ─────────────

String _activityRelativeLabel(BuildContext context, DateTime then) {
  final t = AppLocalizations.of(context)!;
  final now = DateTime.now();
  final d = now.difference(then);
  if (d.inSeconds < 60) return t.evidenceCommentsNow;
  if (d.inMinutes < 60) return t.evidenceCommentsMinutesAgo(d.inMinutes);
  if (d.inHours < 24) return t.evidenceCommentsHoursAgo(d.inHours);
  if (d.inDays < 7) return t.homeActivityDaysShort(d.inDays);
  return DateFormat.yMMMd(Localizations.localeOf(context).toString())
      .format(then);
}

void _openRecentWorkImage(BuildContext context, RecentWorkImageItem item) {
  final q = <String, String>{
    'url': item.url,
    'type': item.type,
    // Só evidência direta ao projeto usa GET .../projects/:pid/evidences/:id/comments
    if (item.source == 'direct') 'projectId': item.projectId,
  };
  context.push(
    Uri(path: '/execution/evidence/${item.id}', queryParameters: q).toString(),
  );
}

class _RecentActivitySection extends ConsumerWidget {
  const _RecentActivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final imagesAsync = ref.watch(recentWorkImagesProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: t.homeRecentActivity,
            onSeeAll: () => context.go('/projects'),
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
                    color: context.ox.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    t.homeNoRecentPhotos,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.ox.textMuted,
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
                        : t.defaultWorkerName;
                    return _RecentImageTile(
                      imageUrl: item.url,
                      relativeLabel: _activityRelativeLabel(context, when),
                      uploaderName: name,
                      isVideo: item.type.startsWith('video/'),
                      onTap: () => _openRecentWorkImage(context, item),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RecentImageTile extends StatelessWidget {
  const _RecentImageTile({
    required this.imageUrl,
    required this.relativeLabel,
    required this.uploaderName,
    required this.isVideo,
    required this.onTap,
  });

  final String imageUrl;
  final String relativeLabel;
  final String uploaderName;
  final bool isVideo;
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
                    child: isVideo
                        ? _VideoThumbnailPlaceholder(url: imageUrl)
                        : OxCachedNetworkImage(
                            imageUrl: imageUrl,
                            width: 104,
                            height: 104,
                            fit: BoxFit.cover,
                            placeholderBorderRadius: 14,
                            errorWidget: (_, __, ___) => Container(
                              color: context.ox.surface2,
                              alignment: Alignment.center,
                              child: Icon(
                                LucideIcons.imageOff,
                                color: context.ox.textMuted,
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
              style: TextStyle(
                color: context.ox.textStrong.withValues(alpha: 0.75),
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

class _VideoThumbnailPlaceholder extends StatelessWidget {
  const _VideoThumbnailPlaceholder({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F2744), Color(0xFF1A3F6F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -16,
            top: -16,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: const Icon(
              LucideIcons.play,
              color: Colors.white,
              size: 16,
            ),
          ),
          Positioned(
            bottom: 7,
            left: 7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'VIDEO',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentActivitySkeleton extends StatelessWidget {
  const _RecentActivitySkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: context.ox.surface2,
      highlightColor: context.ox.surface3,
      child: SizedBox(
        height: 148,
        child: Row(
          children: List.generate(
            5,
            (i) => Padding(
              padding: EdgeInsets.only(right: i < 4 ? 12 : 0),
              child: Column(
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: context.ox.surface2,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 72,
                    height: 10,
                    decoration: BoxDecoration(
                      color: context.ox.surface2,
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

// ─── Workspace / Jobs ────────────────────────────────────────────────────────

class _WorkspaceSection extends StatefulWidget {
  const _WorkspaceSection({required this.jobsAsync, required this.onRetry});
  final AsyncValue<List<JobModel>> jobsAsync;
  final VoidCallback onRetry;

  @override
  State<_WorkspaceSection> createState() => _WorkspaceSectionState();
}

class _WorkspaceSectionState extends State<_WorkspaceSection> {
  // 0 = Todos, 1 = Hoje, 2 = Amanhã
  int _dateFilterIndex = 0;

  List<({JobModel job, JobPhaseModel phase})> _extractPhases(List<JobModel> jobs) {
    final result = <({JobModel job, JobPhaseModel phase})>[];
    for (final job in jobs) {
      for (final phase in job.phases) {
        if (!['completed', 'validated', 'rejected'].contains(phase.status)) {
          result.add((job: job, phase: phase));
        }
      }
    }
    result.sort((a, b) {
      final aRunning = a.phase.status == 'in_progress';
      final bRunning = b.phase.status == 'in_progress';
      if (aRunning != bRunning) return aRunning ? -1 : 1;
      final aDate = a.phase.scheduledStartAt;
      final bDate = b.phase.scheduledStartAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return aDate.compareTo(bDate);
    });
    if (_dateFilterIndex > 0) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));
      return result.where((e) {
        final date = e.phase.scheduledStartAt;
        if (date == null) return false;
        // Convert to local time before extracting date parts (API returns UTC)
        final local = date.toLocal();
        final d = DateTime(local.year, local.month, local.day);
        switch (_dateFilterIndex) {
          case 1:
            return d == today;
          case 2:
            return d == tomorrow;
          default:
            return true;
        }
      }).toList();
    }
    return result;
  }

  // Index 3 = "Sem Fases" mode; 0-2 are date filters
  static const int _kPhaselessIndex = 3;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final dateFilterLabels = [
      t.homeDateFilterAll,
      t.homeDateFilterToday,
      t.homeDateFilterTomorrow,
    ];

    // Detect phaseless jobs from current data (null when loading/error)
    final phaselessJobs = widget.jobsAsync.valueOrNull
            ?.where((j) => j.phases.isEmpty)
            .toList() ??
        [];
    final hasPhaselessJobs = phaselessJobs.isNotEmpty;

    final isPhaselessMode = _dateFilterIndex == _kPhaselessIndex;
    final isDateFiltered = _dateFilterIndex > 0 && !isPhaselessMode;
    final isAnyFiltered = _dateFilterIndex > 0;

    final currentLabel = isPhaselessMode
        ? t.homeDateFilterPhaseless
        : dateFilterLabels[_dateFilterIndex];
    final currentIcon =
        isPhaselessMode ? LucideIcons.folderX : LucideIcons.calendarDays;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + filter in same row
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                  title: t.homeMyWork,
                ),
              ),
              PopupMenuButton<int>(
                onSelected: (v) => setState(() => _dateFilterIndex = v),
                color: context.ox.surface2,
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: context.ox.divider),
                ),
                offset: const Offset(0, 40),
                itemBuilder: (_) {
                  final items = <PopupMenuEntry<int>>[];
                  // Date filter options
                  for (var i = 0; i < dateFilterLabels.length; i++) {
                    final isSelected = _dateFilterIndex == i;
                    items.add(PopupMenuItem<int>(
                      value: i,
                      height: 40,
                      child: _FilterMenuRow(
                        label: dateFilterLabels[i],
                        isSelected: isSelected,
                      ),
                    ));
                  }
                  // "Sem Fases" option — only when relevant
                  if (hasPhaselessJobs) {
                    items.add(const PopupMenuDivider(height: 8));
                    final isSelected = isPhaselessMode;
                    items.add(PopupMenuItem<int>(
                      value: _kPhaselessIndex,
                      height: 40,
                      child: _FilterMenuRow(
                        label: t.homeDateFilterPhaseless,
                        isSelected: isSelected,
                        icon: LucideIcons.folderX,
                        badge: phaselessJobs.length,
                      ),
                    ));
                  }
                  return items;
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: isAnyFiltered
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : context.ox.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isAnyFiltered
                          ? AppColors.primary.withValues(alpha: 0.55)
                          : context.ox.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        currentIcon,
                        size: 13,
                        color: isAnyFiltered
                            ? AppColors.primary
                            : context.ox.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        currentLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isAnyFiltered
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: isAnyFiltered
                              ? AppColors.primary
                              : context.ox.textMuted,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.chevronDown,
                        size: 11,
                        color: isAnyFiltered
                            ? AppColors.primary
                            : context.ox.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          widget.jobsAsync.when(
            loading: () => Column(
              children: List.generate(
                2,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _ProjectCardSkeleton(),
                ),
              ),
            ),
            error: (e, _) {
              if (_isNoProjectsError(e)) {
                return OxEmptyState(
                  icon: LucideIcons.briefcase,
                  title: t.homeNoAssignedProjectTitle,
                  subtitle: t.homeNoAssignedProjectSubtitle,
                );
              }
              return _ErrorCard(
                message: UserErrorMessage.from(e, Localizations.localeOf(context)),
                onRetry: widget.onRetry,
              );
            },
            data: (jobs) {
              // "Sem Fases" mode: show projects with no phases
              if (isPhaselessMode) {
                if (phaselessJobs.isEmpty) {
                  return OxEmptyState(
                    icon: LucideIcons.folderX,
                    title: t.homeNoPhaselessProjects,
                    subtitle: t.homeNoPhaselessProjectsSubtitle,
                  );
                }
                return Column(
                  children: phaselessJobs
                      .map((job) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PhaselessJobCard(job: job),
                          ))
                      .toList(),
                );
              }

              // Date filter mode
              final phases = _extractPhases(jobs);
              if (phases.isEmpty) {
                return OxEmptyState(
                  icon: LucideIcons.layers,
                  title: t.homeNoProjectFound,
                  subtitle: t.homeNoProjectFoundSubtitle,
                );
              }
              return Column(
                children: phases
                    .take(8)
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _PhaseCard(job: e.job, phase: e.phase),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Filter menu row helper ──────────────────────────────────────────────────

class _FilterMenuRow extends StatelessWidget {
  const _FilterMenuRow({
    required this.label,
    required this.isSelected,
    this.icon,
    this.badge,
  });

  final String label;
  final bool isSelected;
  final IconData? icon;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 18,
          child: isSelected
              ? Icon(LucideIcons.check, size: 13, color: AppColors.primary)
              : (icon != null
                  ? Icon(icon, size: 13, color: context.ox.textMuted)
                  : null),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? AppColors.primary : context.ox.textStrong,
            fontFamily: 'Inter',
          ),
        ),
        if (badge != null && badge! > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$badge',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Phaseless job card ──────────────────────────────────────────────────────

class _PhaselessJobCard extends StatelessWidget {
  const _PhaselessJobCard({required this.job});

  final JobModel job;

  static const _kChipColor = Color(0xFFFF9500);
  static const _kGradientStart = Color(0xFF1F0D00);
  static const _kGradientEnd = Color(0xFF4A2400);

  String? _deadlineLabel() {
    final d = job.deadline;
    if (d == null) return null;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final deadline = _deadlineLabel();

    return GestureDetector(
      onTap: () => context.push('/jobs/${job.id}'),
      child: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kGradientStart, _kGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Stack(
        children: [
          // Decorative circle — mirrors _PhaseCard
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: chip + deadline
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kChipColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _kChipColor.withValues(alpha: 0.50)),
                    ),
                    child: Text(
                      t.homeDateFilterPhaseless.toUpperCase(),
                      style: const TextStyle(
                        color: _kChipColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (deadline != null) ...[
                    const Icon(LucideIcons.calendarDays,
                        size: 12, color: Colors.white54),
                    const SizedBox(width: 4),
                    Text(
                      deadline,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              // Main content row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Inter',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (job.location.isNotEmpty)
                          Row(
                            children: [
                              const Icon(LucideIcons.mapPin,
                                  size: 11, color: Colors.white54),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  job.location,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Icon placeholder — replaces phase thumbnail
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10)),
                    ),
                    child: const Icon(LucideIcons.folderX,
                        size: 22, color: _kChipColor),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}

bool _isNoProjectsError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    return status == 403 || status == 404;
  }
  return false;
}

// ─── Phase Card ───────────────────────────────────────────────────────────────

class _PhaseCard extends StatelessWidget {
  const _PhaseCard({required this.job, required this.phase});
  final JobModel job;
  final JobPhaseModel phase;

  String _phaseStatusLabel(AppLocalizations t) {
    switch (phase.status) {
      case 'in_progress':
        return t.phaseStatusInProgress;
      case 'under_review':
        return t.phaseStatusUnderReview;
      case 'pending':
        return t.phaseStatusPending;
      default:
        return phase.status;
    }
  }

  Color _statusColor() {
    switch (phase.status) {
      case 'in_progress':
        return const Color(0xFF22D3EE);
      case 'under_review':
        return const Color(0xFFF59E0B);
      default:
        return Colors.white54;
    }
  }

  String? _scheduledTime() {
    final start = phase.scheduledStartAt;
    final end = phase.scheduledEndAt;
    if (start == null) return null;
    final startStr = '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';
    if (end == null) return startStr;
    final endStr = '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';
    return '$startStr–$endStr';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final canTimer = phase.status == 'pending' || phase.status == 'in_progress';
    final scheduledTime = _scheduledTime();

    return GestureDetector(
      onTap: () => context.push('/execution/${phase.id}'),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F2744), Color(0xFF1A3F6F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(20),
        child: Stack(
          children: [
            // Decorative circle
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: status chip + scheduled time
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _statusColor().withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _statusColor().withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        _phaseStatusLabel(t).toUpperCase(),
                        style: TextStyle(
                          color: _statusColor(),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (scheduledTime != null) ...[
                      const Icon(LucideIcons.clock3, size: 12, color: Colors.white54),
                      const SizedBox(width: 4),
                      Text(
                        scheduledTime,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                    if (canTimer) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 158),
                        child: PhaseTimerCompact(
                          phaseId: phase.id,
                          variant: TimerCompactVariant.onGradient,
                          tapToToggle: true,
                          canStart: canTimer,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                // Phase name + thumbnail
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            phase.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          // Phase order + project name
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Fase ${phase.order}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  job.title,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Builder(builder: (context) {
                      final thumbEvidence = phase.evidences
                          .where((e) => e.isImage)
                          .fold<JobCoverEvidence?>(null, (_, e) => _ ?? e);
                      if (thumbEvidence == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: OxCachedNetworkImage(
                            imageUrl: thumbEvidence.url,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            placeholderBorderRadius: 10,
                            memCacheWidth: 128,
                            memCacheHeight: 128,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 16),
                // Action buttons
                if (canTimer)
                  GestureDetector(
                    onTap: () {},
                    behavior: HitTestBehavior.opaque,
                    child: PhaseTimerCompactActions(
                      phaseId: phase.id,
                      homeProjectCard: true,
                      canStart: canTimer,
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/execution/${phase.id}'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                        ),
                      ),
                      icon: const Icon(LucideIcons.arrowRight, size: 16),
                      label: const Text('Ver Fase'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Project Card Skeleton ─────────────────────────────────────────────────────

class _ProjectCardSkeleton extends StatelessWidget {
  const _ProjectCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: context.ox.surface2,
      highlightColor: context.ox.surface3,
      child: Container(
        height: 230,
        decoration: BoxDecoration(
          color: context.ox.surface2,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(LucideIcons.circleAlert, color: AppColors.error, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 13,
                fontFamily: 'Inter',
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: const Text(
                  'Tentar novamente',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Section Header ─────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onSeeAll});
  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: 'Inter',
          ),
        ),
        const Spacer(),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: const Text(
              'Ver tudo',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
                fontFamily: 'Inter',
              ),
            ),
          ),
      ],
    );
  }
}
