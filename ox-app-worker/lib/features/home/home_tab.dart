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
import '../jobs/jobs_provider.dart';
import '../notifications/notifications_provider.dart';
import '../profile/profile_provider.dart';
import 'crew_context_provider.dart';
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
          ref.invalidate(activeJobsProvider);
          ref.invalidate(recentWorkImagesProvider);
          ref.invalidate(crewContextProvider);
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
              child: _WorkspaceSection(jobsAsync: jobsAsync),
            ),

            const SliverToBoxAdapter(child: _MyTeamSection()),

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
      (LucideIcons.camera, 'Evidência', () => context.push('/camera')),
      (LucideIcons.wrench, t.navTools, () => context.go('/tools')),
      (LucideIcons.mapPin, t.homeQuickActionMap, () => context.push('/worker-map')),
      (LucideIcons.arrowUpFromLine, 'Sync', () => context.push('/sync')),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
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
                color: Theme.of(context).colorScheme.onSurface,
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

class _MyTeamSection extends ConsumerWidget {
  const _MyTeamSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final async = ref.watch(crewContextProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: t.homeTeamSectionTitle),
          const SizedBox(height: 12),
          async.when(
            loading: () => Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.ox.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.ox.divider),
              ),
              child: Shimmer.fromColors(
                baseColor: context.ox.surface2,
                highlightColor: context.ox.surface3,
                child: Container(
                  height: 72,
                  decoration: BoxDecoration(
                    color: context.ox.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            error: (_, __) => _teamEmptyCard(t.homeTeamEmpty, context),
            data: (payload) {
              final hasProjects = payload.projectTeams.isNotEmpty;
              final hasCrews = payload.crews.isNotEmpty;
              if (!hasProjects && !hasCrews) {
                return _teamEmptyCard(t.homeTeamEmpty, context);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasProjects) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        t.homeProjectPeersTitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.ox.textMuted,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                    ...payload.projectTeams.map(
                      (pt) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _ProjectTeamCard(team: pt),
                      ),
                    ),
                  ],
                  if (hasCrews) ...[
                    if (hasProjects) const SizedBox(height: 6),
                    Padding(
                      padding: EdgeInsets.only(bottom: 8, top: hasProjects ? 4 : 0),
                      child: Text(
                        t.homeCrewGroupsTitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.ox.textMuted,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                    ...payload.crews.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _CrewCard(crew: c),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _teamEmptyCard(String message, BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.ox.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.users, size: 18, color: context.ox.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: context.ox.textMuted,
                fontSize: 13,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _memberInitials(String name) {
  final t = name.trim();
  if (t.isEmpty) return '?';
  final parts = t.split(RegExp(r'\s+'));
  if (parts.length >= 2) {
    final a = parts[0].isNotEmpty ? parts[0][0] : '';
    final b = parts[1].isNotEmpty ? parts[1][0] : '';
    return ('$a$b').toUpperCase();
  }
  if (t.length >= 2) return t.substring(0, 2).toUpperCase();
  return t[0].toUpperCase();
}

/// Compact trailing avatars: max 4 slots; if more than 4 members, shows 3 faces + "+N".
class _MemberAvatarRow extends StatelessWidget {
  const _MemberAvatarRow({required this.members});

  final List<CrewContextMember> members;

  static const double _size = 28;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) return const SizedBox.shrink();

    final showOverflow = members.length > 4;
    final visible = showOverflow ? members.take(3).toList() : members;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          _MemberAvatarChip(member: visible[i]),
        ],
        if (showOverflow) ...[
          const SizedBox(width: 4),
          Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.ox.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: context.ox.divider),
            ),
            child: Text(
              '+${members.length - 3}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: context.ox.textMuted,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MemberAvatarChip extends StatelessWidget {
  const _MemberAvatarChip({required this.member});

  final CrewContextMember member;

  @override
  Widget build(BuildContext context) {
    const size = _MemberAvatarRow._size;
    final initials = _memberInitials(member.name);
    final url = member.avatarUrl?.trim();

    final ring = BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: member.isMe ? AppColors.primary : context.ox.divider,
        width: member.isMe ? 1.5 : 1,
      ),
    );

    final fallback = _initialsFallback(initials, member.isMe, context);
    Widget child;
    if (url != null && url.isNotEmpty) {
      child = ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: OxCachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholderBorderRadius: size / 2,
            errorWidget: (_, __, ___) => fallback,
          ),
        ),
      );
    } else {
      child = fallback;
    }

    return Container(
      width: size,
      height: size,
      decoration: ring,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _initialsFallback(String initials, bool isMe, BuildContext context) {
    return Container(
      width: _MemberAvatarRow._size,
      height: _MemberAvatarRow._size,
      color: isMe ? AppColors.primary : context.ox.surface2,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isMe ? Colors.white : context.ox.textMuted,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}

class _ProjectTeamCard extends StatelessWidget {
  const _ProjectTeamCard({required this.team});
  final ProjectTeamContext team;

  @override
  Widget build(BuildContext context) {
    final p = team.project;
    return InkWell(
      onTap: () => context.push('/jobs/${p.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: context.ox.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(
              LucideIcons.folderKanban,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                p.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: context.ox.textStrong,
                  fontFamily: 'Inter',
                ),
              ),
            ),
            const SizedBox(width: 8),
            _MemberAvatarRow(members: team.members),
          ],
        ),
      ),
    );
  }
}

class _CrewCard extends StatelessWidget {
  const _CrewCard({required this.crew});
  final CrewContextCrew crew;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.ox.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.users,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              crew.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.ox.textStrong,
                fontFamily: 'Inter',
              ),
            ),
          ),
          const SizedBox(width: 8),
          _MemberAvatarRow(members: crew.members),
        ],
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
                    child: OxCachedNetworkImage(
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
                color: context.ox.textMuted,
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
  const _WorkspaceSection({required this.jobsAsync});
  final AsyncValue<List<JobModel>> jobsAsync;

  @override
  State<_WorkspaceSection> createState() => _WorkspaceSectionState();
}

class _WorkspaceSectionState extends State<_WorkspaceSection> {
  int _filterIndex = 0;

  List<JobModel> _applyFilter(List<JobModel> jobs) {
    switch (_filterIndex) {
      case 1:
        return jobs.where((j) => j.isExecuting).toList();
      default:
        return jobs;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final filters = [
      t.homeFilterRecent,
      t.homeFilterActive,
      t.homeFilterFavorites,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: t.homeMyWork,
            onSeeAll: () => context.go('/projects'),
          ),
          const SizedBox(height: 12),
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(filters.length, (i) {
                final selected = _filterIndex == i;
                return Padding(
                  padding: EdgeInsets.only(right: i < filters.length - 1 ? 8 : 0),
                  child: GestureDetector(
                    onTap: () => setState(() => _filterIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : context.ox.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.primary : context.ox.divider,
                        ),
                      ),
                      child: Text(
                        filters[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: selected ? Colors.white : context.ox.textMuted,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          // Jobs list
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
                message:
                    UserErrorMessage.from(e, Localizations.localeOf(context)),
              );
            },
            data: (jobs) {
              final filtered = _applyFilter(jobs);
              if (filtered.isEmpty) {
                return OxEmptyState(
                  icon: LucideIcons.briefcase,
                  title: t.homeNoProjectFound,
                  subtitle: t.homeNoProjectFoundSubtitle,
                );
              }
              return Column(
                children: filtered
                    .take(5)
                    .map((j) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ProjectCard(job: j),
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

bool _isNoProjectsError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    return status == 403 || status == 404;
  }
  return false;
}

// ─── Project Card ─────────────────────────────────────────────────────────────

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.job});
  final JobModel job;

  String _statusLabel(AppLocalizations t) {
    switch (job.status) {
      case 'in_execution':
        return t.statusInExecution;
      case 'contract_signed':
        return t.statusContractSigned;
      case 'active_escrow':
        return t.statusActiveEscrow;
      case 'matched':
        return t.projectStatusAwaiting;
      case 'closing':
        return t.projectStatusClosing;
      case 'closed':
        return t.projectStatusClosed;
      default:
        return job.status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final progress = job.phases.isEmpty
        ? 0.0
        : job.completedPhases / job.phases.length;
    return GestureDetector(
      onTap: () => context.push('/jobs/${job.id}'),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0B5C6B), Color(0xFF14B8C8)],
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
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(t).toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Inter',
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Title
                Text(
                  job.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (job.phases.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Fase ${job.completedPhases + 1} de ${job.phases.length}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Progress
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: const AlwaysStoppedAnimation(Colors.white),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                // Continue button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/jobs/${job.id}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    icon: const Icon(LucideIcons.play, size: 16),
                    label: const Text('Continuar'),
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

class _ProjectCardSkeleton extends StatelessWidget {
  const _ProjectCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: context.ox.surface2,
      highlightColor: context.ox.surface3,
      child: Container(
        height: 190,
        decoration: BoxDecoration(
          color: context.ox.surface2,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.error,
          fontSize: 13,
          fontFamily: 'Inter',
        ),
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
