import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_cached_network_image.dart';
import '../../core/widgets/ox_loading.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_provider.dart';
import 'tools_provider.dart';

(String, Color, Color) _badgeLabelAndColors(
  AppLocalizations t,
  ToolInventoryBadgeKind kind,
  String holderName,
  BuildContext context,
) {
  switch (kind) {
    case ToolInventoryBadgeKind.available:
      return (
        t.toolsAvailable,
        AppColors.success,
        Colors.white,
      );
    case ToolInventoryBadgeKind.withMe:
      return (
        t.toolsYouHave,
        AppColors.info,
        Colors.white,
      );
    case ToolInventoryBadgeKind.awaitingAdminMine:
      return (
        t.toolsBadgeAwaitingAdmin,
        const Color(0xFFD97706),
        Colors.white,
      );
    case ToolInventoryBadgeKind.inUseOther:
      return (
        t.toolsInUseBy(holderName),
        context.ox.surface3,
        context.ox.textStrong,
      );
    case ToolInventoryBadgeKind.awaitingAdminOther:
      return (
        t.toolsPendingHandoff(holderName),
        const Color(0xFFEA580C),
        Colors.white,
      );
  }
}

class ToolsScreen extends ConsumerStatefulWidget {
  const ToolsScreen({super.key});

  @override
  ConsumerState<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends ConsumerState<ToolsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final categoriesAsync = ref.watch(toolCategoriesProvider);
    final workerAsync = ref.watch(workerProfileProvider);
    final myWorkerId = workerAsync.valueOrNull?.id;

    return categoriesAsync.when(
      data: (cats) {
        return DefaultTabController(
          length: cats.length + 1,
          child: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 12,
                    left: 20,
                    right: 20,
                    bottom: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.toolsTitle,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Search
                      TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: t.toolsSearchHint,
                          prefixIcon: Icon(
                            LucideIcons.search,
                            size: 18,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.4),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      // Category tabs as chips
                      TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        dividerColor: Colors.transparent,
                        indicator: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelColor: Colors.white,
                        unselectedLabelColor: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                        labelStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                        tabs: [
                          Tab(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(t.toolsTabAll),
                            ),
                          ),
                          ...cats.map(
                            (c) => Tab(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(c.name),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _ToolsGrid(
                        categoryKey: null,
                        myWorkerId: myWorkerId,
                        searchQuery: _searchCtrl.text.trim(),
                      ),
                      ...cats.map(
                        (c) => _ToolsGrid(
                          categoryKey: c.id,
                          myWorkerId: myWorkerId,
                          searchQuery: _searchCtrl.text.trim(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              '${t.toolsLoadError}: $e',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.ox.textMuted,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolsGrid extends ConsumerWidget {
  const _ToolsGrid({
    required this.categoryKey,
    required this.myWorkerId,
    required this.searchQuery,
  });

  final String? categoryKey;
  final String? myWorkerId;
  final String searchQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final toolsAsync = ref.watch(toolsListProvider(categoryKey));

    return toolsAsync.when(
      data: (tools) {
        if (tools.isEmpty) {
          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async => ref.invalidate(toolsListProvider(categoryKey)),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                OxEmptyState(
                  icon: LucideIcons.wrench,
                  title: t.toolsEmpty,
                  subtitle: t.toolsEmptySubtitle,
                ),
              ],
            ),
          );
        }

        final q = searchQuery.toLowerCase();
        final filtered = q.isEmpty
            ? tools
            : tools
                .where((x) => x.name.toLowerCase().contains(q))
                .toList();

        if (filtered.isEmpty) {
          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async => ref.invalidate(toolsListProvider(categoryKey)),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                OxEmptyState(
                  icon: LucideIcons.search,
                  title: t.toolsEmptySearch,
                  subtitle: t.toolsSearchHint,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.accent,
          onRefresh: () async => ref.invalidate(toolsListProvider(categoryKey)),
          child: GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, i) {
              final tool = filtered[i];
              final kind = toolInventoryBadgeKind(tool, myWorkerId);
              final co = tool.activeCheckout;
              return _ToolTile(
                tool: tool,
                badgeKind: kind,
                holderName: co?.holderName ?? '',
                onTap: () => context.push('/tools/${tool.id}'),
              );
            },
          ),
        );
      },
      loading: () => GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => const OxToolCardSkeleton(),
      ),
      error: (e, _) => Center(child: Text('${t.toolsLoadError}: $e')),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.tool,
    required this.badgeKind,
    required this.holderName,
    required this.onTap,
  });

  final ToolModel tool;
  final ToolInventoryBadgeKind badgeKind;
  final String holderName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final style = _badgeLabelAndColors(t, badgeKind, holderName, context);
    final label = style.$1;
    final bg = style.$2;
    final fg = style.$3;

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (tool.imageUrl != null && tool.imageUrl!.isNotEmpty)
                    OxCachedNetworkImage(
                      imageUrl: tool.imageUrl!,
                      fit: BoxFit.cover,
                      placeholderBorderRadius: 12,
                      errorWidget: (_, __, ___) => Container(
                        color: context.ox.surface2,
                        child: Center(
                          child: Icon(
                            LucideIcons.wrench,
                            size: 32,
                            color: context.ox.textMuted,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      color: context.ox.surface2,
                      child: Center(
                        child: Icon(
                          LucideIcons.wrench,
                          size: 36,
                          color: context.ox.textMuted,
                        ),
                      ),
                    ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 120),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: bg.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                tool.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.ox.textStrong,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
