import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_loading.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../features/auth/auth_me_provider.dart';
import 'project_provider.dart';
import 'recent_work_images_provider.dart';
import 'widgets/project_card.dart';
import 'widgets/recent_activity_photos_section.dart';
import '../../l10n/app_localizations.dart';

final _filterProvider = StateProvider<String>((ref) => 'all');

class ProjectsListScreen extends ConsumerWidget {
  const ProjectsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final projectsAsync = ref.watch(projectsProvider);
    final filter = ref.watch(_filterProvider);
    final meAsync = ref.watch(authMeProvider);
    final me = meAsync.valueOrNull;

    final firstName = _firstName(me?.name ??
        me?.email ??
        Supabase.instance.client.auth.currentUser?.email ??
        '');

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        body: _ProjectsListBody(
          projectsAsync: projectsAsync,
          filter: filter,
          firstName: firstName,
          me: me,
        ),
      ),
    );
  }
}

String _greeting(AppLocalizations l) {
  final h = DateTime.now().hour;
  if (h < 12) return l.greetingMorning;
  if (h < 18) return l.greetingAfternoon;
  return l.greetingEvening;
}

String _firstName(String name) {
  if (name.isEmpty) return '';
  final cleaned = name.contains('@') ? name.split('@').first : name;
  return cleaned.split(' ').first;
}

class _ProjectsListBody extends ConsumerWidget {
  const _ProjectsListBody({
    required this.projectsAsync,
    required this.filter,
    required this.firstName,
    required this.me,
  });

  final AsyncValue<List<ProjectModel>> projectsAsync;
  final String filter;
  final String firstName;
  final dynamic me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final projects = projectsAsync.valueOrNull ?? const <ProjectModel>[];
    final filtered = filter == 'all'
        ? projects
        : filter == 'active'
            ? projects
                .where((p) => [
                      'in_execution',
                      'active_escrow',
                      'contract_signed',
                      'matched',
                    ].contains(p.status))
                .toList()
            : projects.where((p) => p.status == 'closed').toList();

    final loading = projectsAsync.isLoading;
    final activeCount = projects.where((p) => p.status != 'closed').length;

    return RefreshIndicator(
      color: colors.accent,
      onRefresh: () async {
        ref.invalidate(projectsProvider);
        ref.invalidate(recentWorkImagesProvider);
        await ref.read(projectsProvider.future);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Greeting SliverAppBar
          SliverAppBar(
            expandedHeight: 160,
            floating: true,
            snap: true,
            pinned: false,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.none,
              background: Container(
                decoration: BoxDecoration(
                  color: colors.appBackground,
                ),
                padding: const EdgeInsets.fromLTRB(24, 56, 24, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firstName.isNotEmpty
                                ? '${_greeting(l)}, $firstName 👋'
                                : '${_greeting(l)} 👋',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Inter',
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l.projectsActive(activeCount),
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 14,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                    ),
                    ProfileAvatar(
                      radius: 22,
                      imageUrl: me?.avatarUrl,
                      label: me?.name ?? me?.email ?? '',
                      emphasizeBorder: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Filter chips
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            sliver: SliverToBoxAdapter(
              child: _FilterChips(selected: filter),
            ),
          ),
          // Recent activity
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
            sliver: SliverToBoxAdapter(
              child: RecentActivityPhotosSection(),
            ),
          ),
          if (loading)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 96),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: OxProjectCardSkeleton(),
                  ),
                  childCount: 3,
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OxEmptyState(
                    icon: LucideIcons.folderOpen,
                    title: l.projectsEmpty,
                    subtitle: l.projectsEmptySubtitle,
                    ctaLabel: l.redeemAddByLink,
                    onCta: () => context.push('/redeem'),
                  ),
                ],
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 96),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => ProjectCard(project: filtered[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChips extends ConsumerWidget {
  const _FilterChips({required this.selected});

  final String selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final options = [
      ('all', l.projectsFilterAll),
      ('active', l.projectsFilterActive),
      ('closed', l.projectsFilterClosed),
    ];

    return Row(
      children: options.map((opt) {
        final isSelected = selected == opt.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => ref.read(_filterProvider.notifier).state = opt.$1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected ? colors.primaryDim : colors.bgElevated,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: isSelected ? colors.primaryBlue : colors.borderDefault,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                opt.$2,
                style: TextStyle(
                  color: isSelected ? colors.primaryBlue : colors.textSecondary,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
