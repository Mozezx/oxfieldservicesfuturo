import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../core/widgets/ox_input.dart';
import '../../l10n/app_localizations.dart';
import '../../core/errors/user_error_message.dart';
import 'workers_provider.dart';

class WorkersListScreen extends ConsumerStatefulWidget {
  const WorkersListScreen({super.key});

  @override
  ConsumerState<WorkersListScreen> createState() => _WorkersListScreenState();
}

class _WorkersListScreenState extends ConsumerState<WorkersListScreen> {
  final _search = TextEditingController();
  bool? _available;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final filters = WorkerFilters(available: _available, search: _search.text);
    final workers = ref.watch(adminWorkersProvider(filters));
    return Scaffold(
      appBar: OxAppBar(title: t.workersTitle),
      body: RefreshIndicator(
        onRefresh: () async =>
            ref.refresh(adminWorkersProvider(filters).future),
        child: workers.when(
          data: (items) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: OxInput(
                  label: t.search,
                  controller: _search,
                  hint: t.workersSearchHint,
                  prefixIcon: Icons.search,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(t.all),
                      selected: _available == null,
                      onSelected: (_) => setState(() => _available = null),
                    ),
                    ChoiceChip(
                      label: Text(t.available),
                      selected: _available == true,
                      onSelected: (_) => setState(() => _available = true),
                    ),
                    ChoiceChip(
                      label: Text(t.unavailable),
                      selected: _available == false,
                      onSelected: (_) => setState(() => _available = false),
                    ),
                  ],
                ),
              ),
              ...items.map(
                (w) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: OxCard(
                    onTap: () => context.push('/workers/${w.id}'),
                    child: Row(
                      children: [
                        Icon(
                          w.available
                              ? Icons.check_circle_outline
                              : Icons.pause_circle_outline,
                          color: w.available
                              ? AppColors.accent
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                w.name,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${w.available ? t.workerAvailableShort : t.workerUnavailableShort} - ${t.ratingLabel(w.rating.toStringAsFixed(1))}',
                                style: const TextStyle(
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Chip(
                          label: Text(
                            t.workerActiveProjectsCount(w.activeAssignmentsCount),
                          ),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: w.activeAssignmentsCount > 0
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : AppColors.surface2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child:
                Text(UserErrorMessage.from(e, Localizations.localeOf(context))),
          ),
        ),
      ),
    );
  }
}

class WorkerDetailScreen extends ConsumerWidget {
  const WorkerDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final worker = ref.watch(adminWorkerDetailProvider(id));
    return worker.when(
      data: (w) => Scaffold(
        appBar: OxAppBar(title: w.name),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OxCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.surface2,
                        child: Text(
                          _initials(w.name),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w.name,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              w.available
                                  ? t.workerAvailableShort
                                  : t.workerUnavailableShort,
                              style: TextStyle(
                                color: w.available
                                    ? AppColors.accent
                                    : AppColors.warning,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.star_outline, color: AppColors.warning),
                      const SizedBox(width: 6),
                      Text(
                        t.ratingDetail(w.rating.toStringAsFixed(1)),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OxCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Skills',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (w.skills.isEmpty)
                    Text(t.noSkills,
                        style: const TextStyle(color: AppColors.textSecondary))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: w.skills
                          .map(
                            (skill) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.surface2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Text(
                                skill,
                                style: const TextStyle(
                                    color: AppColors.textPrimary, fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.workerVisibilityTitle,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.workerVisibilityStandard),
                    value: 'standard',
                    groupValue: w.accessTier,
                    onChanged: (v) async {
                      if (v == null) return;
                      try {
                        await updateWorkerAccessTier(
                          ref,
                          workerId: id,
                          accessTier: v,
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                UserErrorMessage.from(
                                  e,
                                  Localizations.localeOf(context),
                                ),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.workerVisibilityRestricted),
                    value: 'restricted',
                    groupValue: w.accessTier,
                    onChanged: (v) async {
                      if (v == null) return;
                      try {
                        await updateWorkerAccessTier(
                          ref,
                          workerId: id,
                          accessTier: v,
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                UserErrorMessage.from(
                                  e,
                                  Localizations.localeOf(context),
                                ),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        body: Center(
            child: Text(
                UserErrorMessage.from(e, Localizations.localeOf(context)))),
      ),
    );
  }
}

String _initials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'W';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}
