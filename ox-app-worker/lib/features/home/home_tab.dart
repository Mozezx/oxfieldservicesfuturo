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
import '../../core/widgets/ox_empty_state.dart';
import '../../l10n/app_localizations.dart';
import '../execution/execution_provider.dart';
import '../jobs/jobs_provider.dart';
import '../notifications/notifications_provider.dart';
import '../profile/profile_provider.dart';
import 'crew_context_provider.dart';
import '../projects/project_labels_store.dart';
import 'recent_work_images_provider.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workerAsync = ref.watch(workerProfileProvider);
    final jobsAsync = ref.watch(activeJobsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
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

            const SliverToBoxAdapter(child: SizedBox(height: 24)),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final name = workerAsync.maybeWhen(
      data: (w) => w?.name?.split(' ').first ?? t.defaultWorkerName,
      orElse: () => t.defaultWorkerName,
    );
    final avatarUrl = workerAsync.maybeWhen(
      data: (w) => w?.avatarUrl,
      orElse: () => null,
    );

    return Container(
      color: AppColors.navBackground,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      child: Row(
        children: [
          // Avatar
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: _AvatarCircle(url: avatarUrl, name: name),
          ),
          const SizedBox(width: 12),
          // Greeting
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_greeting(t)}, $name',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontFamily: 'Inter',
                  ),
                ),
                Text(
                  t.homeHeaderSubtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
          // Actions
          IconButton(
            onPressed: () => context.push('/notifications'),
            icon: const Icon(LucideIcons.bell, size: 22),
            color: AppColors.textSecondary,
          ),
          IconButton(
            onPressed: () => context.push('/sync'),
            icon: const Icon(LucideIcons.arrowUpFromLine, size: 20),
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({this.url, required this.name});
  final String? url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final u = url?.trim();
    if (u == null || u.isEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: Colors.white,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          alignment: Alignment.center,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : 'W',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
              fontFamily: 'Inter',
            ),
          ),
        ),
      );
    }
    return ClipOval(
      child: SizedBox(
        width: 40,
        height: 40,
        child: OxCachedNetworkImage(
          imageUrl: u,
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          placeholderBorderRadius: 20,
          errorWidget: (_, __, ___) => CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'W',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionCard(
              icon: LucideIcons.briefcase,
              label: t.homeQuickActionMyProjects,
              onTap: () => context.go('/projects'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuickActionCard(
              icon: LucideIcons.mapPin,
              label: t.homeQuickActionMap,
              onTap: () => context.push('/worker-map'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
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
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                fontFamily: 'Inter',
              ),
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
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Shimmer.fromColors(
                baseColor: AppColors.surface2,
                highlightColor: AppColors.surface3,
                child: Container(
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            error: (_, __) => _teamEmptyCard(t.homeTeamEmpty),
            data: (payload) {
              final hasProjects = payload.projectTeams.isNotEmpty;
              final hasCrews = payload.crews.isNotEmpty;
              if (!hasProjects && !hasCrews) {
                return _teamEmptyCard(t.homeTeamEmpty);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasProjects) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        t.homeProjectPeersTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                    ...payload.projectTeams.map(
                      (pt) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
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
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                    ...payload.crews.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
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

  Widget _teamEmptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.users, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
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

class _ProjectTeamCard extends StatelessWidget {
  const _ProjectTeamCard({required this.team});
  final ProjectTeamContext team;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final p = team.project;
    return InkWell(
      onTap: () => context.push('/jobs/${p.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.folderKanban,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.location,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              t.homeTeamMembersLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: team.members.map((m) {
                final label = m.isMe ? '${m.name} (${t.homeTeamYou})' : m.name;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: m.isMe ? AppColors.primary : AppColors.textPrimary,
                      fontWeight: m.isMe ? FontWeight.w600 : FontWeight.w500,
                      fontFamily: 'Inter',
                    ),
                  ),
                );
              }).toList(),
            ),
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
    final t = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            crew.name,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFamily: 'Inter',
            ),
          ),
          if (crew.description != null && crew.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              crew.description!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontFamily: 'Inter',
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            t.homeTeamMembersLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: crew.members.map((m) {
              final label = m.isMe ? '${m.name} (${t.homeTeamYou})' : m.name;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: m.isMe ? AppColors.primary : AppColors.textPrimary,
                    fontWeight: m.isMe ? FontWeight.w600 : FontWeight.w500,
                    fontFamily: 'Inter',
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            t.homeTeamProjectsLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 6),
          if (crew.projects.isEmpty)
            Text(
              t.homeTeamNoSharedProjects,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
                fontFamily: 'Inter',
              ),
            )
          else
            Column(
              children: crew.projects.map((p) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    onTap: () => context.push('/jobs/${p.id}'),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            LucideIcons.folderKanban,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.location,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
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
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Text(
                    t.homeNoRecentPhotos,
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
                        color: AppColors.surface2,
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.imageOff,
                          color: AppColors.textTertiary,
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
      highlightColor: AppColors.surface3,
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
                        color: selected ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.divider,
                        ),
                      ),
                      child: Text(
                        filters[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: selected ? Colors.white : AppColors.textSecondary,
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

class _ProjectCard extends ConsumerWidget {
  const _ProjectCard({required this.job});
  final JobModel job;

  Color get _statusColor {
    switch (job.status) {
      case 'in_execution':
        return AppColors.primary;
      case 'contract_signed':
      case 'active_escrow':
        return AppColors.info;
      case 'closing':
        return AppColors.warning;
      case 'closed':
        return AppColors.success;
      default:
        return AppColors.textSecondary;
    }
  }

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
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final progress = job.phases.isEmpty
        ? 0.0
        : job.completedPhases / job.phases.length;
    final evidencesAsync = ref.watch(projectDirectEvidencesProvider(job.id));
    final selectedLabels = job.workerVisibleLabelIds;
    final pinnedLabel = selectedLabels.isNotEmpty
        ? projectLabelById(selectedLabels.first)
        : null;
    final coverUrl = evidencesAsync.maybeWhen(
      data: (items) {
        if (items.isEmpty) return null;
        final sorted = [...items];
        sorted.sort((a, b) {
          final at = a.capturedAt ?? a.uploadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bt = b.capturedAt ?? b.uploadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return at.compareTo(bt);
        });
        for (final item in sorted) {
          if (item.type.startsWith('image/')) return item.url;
        }
        return null;
      },
      orElse: () => null,
    );

    return GestureDetector(
      onTap: () => context.push('/jobs/${job.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              child: Stack(
                children: [
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: coverUrl != null && coverUrl.isNotEmpty
                        ? OxCachedNetworkImage(
                            imageUrl: coverUrl,
                            width: double.infinity,
                            height: 180,
                            fit: BoxFit.cover,
                            placeholderBorderRadius: 13,
                            errorWidget: (_, __, ___) =>
                                _CardFallback(color: _statusColor),
                          )
                        : _CardFallback(color: _statusColor),
                  ),
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x4D000000),
                          Color(0x14000000),
                          Color(0xC2000000),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: pinnedLabel?.backgroundColor ?? Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (pinnedLabel?.label ?? _statusLabel(t)).toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: pinnedLabel?.textColor ?? _statusColor,
                          fontFamily: 'Inter',
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                  // Camera icon (shoot new photo)
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(LucideIcons.camera,
                          color: Colors.white, size: 16),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 98,
                    child: Text(
                      job.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFamily: 'Inter',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (job.location.isNotEmpty)
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.mapPin,
                                size: 12,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  job.location,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                    fontFamily: 'Inter',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        if (job.phases.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: Colors.white24,
                                    valueColor: AlwaysStoppedAnimation(_statusColor),
                                    minHeight: 4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${job.completedPhases}/${job.phases.length}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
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

class _CardFallback extends StatelessWidget {
  const _CardFallback({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.7),
            color.withValues(alpha: 0.3),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        LucideIcons.image,
        color: Colors.white.withValues(alpha: 0.55),
        size: 42,
      ),
    );
  }
}

class _ProjectCardSkeleton extends StatelessWidget {
  const _ProjectCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface2,
      highlightColor: AppColors.surface3,
      child: Container(
        height: 190,
        decoration: BoxDecoration(
          color: AppColors.surface2,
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
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'Inter',
          ),
        ),
        const Spacer(),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Text(
              AppLocalizations.of(context)!.homeSeeAll,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
                fontFamily: 'Inter',
              ),
            ),
          ),
      ],
    );
  }
}
