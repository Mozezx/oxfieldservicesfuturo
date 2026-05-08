import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_loading.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_provider.dart';
import 'tools_provider.dart';

(String, Color, Color) _badgeLabelAndColors(
  AppLocalizations t,
  ToolInventoryBadgeKind kind,
  String holderName,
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
        AppColors.surface3,
        AppColors.textPrimary,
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
            appBar: OxAppBar(
              title: t.toolsTitle,
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primary,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  fontSize: 13,
                ),
                tabs: [
                  Tab(text: t.toolsTabAll),
                  ...cats.map((c) => Tab(text: c.name)),
                ],
              ),
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: t.toolsSearchHint,
                      prefixIcon: const Icon(
                        LucideIcons.search,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      filled: true,
                      fillColor: AppColors.surface2,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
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
      loading: () => Scaffold(
        appBar: OxAppBar(title: t.toolsTitle),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: OxAppBar(title: t.toolsTitle),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              '${t.toolsLoadError}: $e',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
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
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 80),
              OxEmptyState(
                icon: LucideIcons.wrench,
                title: t.toolsEmpty,
                subtitle: t.toolsEmptySubtitle,
              ),
            ],
          );
        }

        final q = searchQuery.toLowerCase();
        final filtered = q.isEmpty
            ? tools
            : tools
                .where((x) => x.name.toLowerCase().contains(q))
                .toList();

        if (filtered.isEmpty) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 80),
              OxEmptyState(
                icon: LucideIcons.search,
                title: t.toolsEmptySearch,
                subtitle: t.toolsSearchHint,
              ),
            ],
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
    final style = _badgeLabelAndColors(t, badgeKind, holderName);
    final label = style.$1;
    final bg = style.$2;
    final fg = style.$3;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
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
                    CachedNetworkImage(
                      imageUrl: tool.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AppColors.surface2,
                        child: const Center(
                          child: Icon(
                            LucideIcons.wrench,
                            size: 32,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surface2,
                        child: const Center(
                          child: Icon(
                            LucideIcons.wrench,
                            size: 32,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      color: AppColors.surface2,
                      child: const Center(
                        child: Icon(
                          LucideIcons.wrench,
                          size: 36,
                          color: AppColors.textSecondary,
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
                        borderRadius: BorderRadius.circular(6),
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
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
