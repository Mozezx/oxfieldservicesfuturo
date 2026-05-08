import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_loading.dart';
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
    final projectsAsync = ref.watch(projectsProvider);
    final filter = ref.watch(_filterProvider);

    return Scaffold(
      appBar: const OxAppBar(showLogo: true),
      body: _ProjectsListBody(
        projectsAsync: projectsAsync,
        filter: filter,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/redeem'),
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.primary,
        tooltip: l.redeemAddByLink,
        child: const Icon(LucideIcons.link, size: 24),
      ),
    );
  }
}

class _ProjectsListBody extends ConsumerWidget {
  const _ProjectsListBody({
    required this.projectsAsync,
    required this.filter,
  });

  final AsyncValue<List<ProjectModel>> projectsAsync;
  final String filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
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
      color: AppColors.accent,
      onRefresh: () async {
        ref.invalidate(projectsProvider);
        ref.invalidate(recentWorkImagesProvider);
        await ref.read(projectsProvider.future);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.projectsTitle,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.projectsActive(activeCount),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _FilterChips(selected: filter),
                ],
              ),
            ),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
            sliver: SliverToBoxAdapter(
              child: RecentActivityPhotosSection(),
            ),
          ),
          if (loading)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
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
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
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
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accent.withValues(alpha: 0.15) : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.accent : AppColors.divider,
                ),
              ),
              child: Text(
                opt.$2,
                style: TextStyle(
                  color: isSelected ? AppColors.accent : AppColors.textSecondary,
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
