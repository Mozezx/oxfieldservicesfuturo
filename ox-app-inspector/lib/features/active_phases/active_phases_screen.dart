import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../core/widgets/ox_error_state.dart';
import '../../l10n/app_localizations.dart';
import 'active_phase_card.dart';
import 'active_phases_map.dart';
import 'active_phases_provider.dart';

class ActivePhasesScreen extends ConsumerWidget {
  const ActivePhasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final phasesAsync = ref.watch(activePhasesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: OxAppBar(
          title: t.activePhasesSectionTitle,
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: context.ox.textMuted,
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: [
              Tab(text: t.tabList),
              Tab(text: t.tabMap),
            ],
          ),
        ),
        body: phasesAsync.when(
          loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
          error: (e, _) => OxErrorState(
            message: t.errorNoInternet,
            icon: LucideIcons.wifiOff,
            onRetry: () => ref.read(activePhasesProvider.notifier).refresh(),
          ),
          data: (phases) => TabBarView(
            children: [
              // ─── Tab 1: Lista ─────────────────────────────────────────
              phases.isEmpty
                  ? OxEmptyState(
                      icon: LucideIcons.activity,
                      message: t.emptyStateNoActivePhases,
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () =>
                          ref.read(activePhasesProvider.notifier).refresh(),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        itemCount: phases.length,
                        itemBuilder: (_, i) =>
                            ActivePhaseCard(phase: phases[i]),
                      ),
                    ),
              // ─── Tab 2: Mapa ──────────────────────────────────────────
              ActivePhasesMap(phases: phases),
            ],
          ),
        ),
      ),
    );
  }
}
