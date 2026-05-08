import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../l10n/app_localizations.dart';
import '../workers/workers_provider.dart';
import 'crews_provider.dart';

class CrewsScreen extends ConsumerStatefulWidget {
  const CrewsScreen({super.key});

  @override
  ConsumerState<CrewsScreen> createState() => _CrewsScreenState();
}

class _CrewsScreenState extends ConsumerState<CrewsScreen> {
  String? _selectedId;

  CrewModel _selectedCrew(List<CrewModel> crews) {
    if (_selectedId != null && crews.any((c) => c.id == _selectedId)) {
      return crews.firstWhere((c) => c.id == _selectedId);
    }
    return crews.first;
  }

  Future<void> _createTeam() async {
    final t = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.crewsNewTeam),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: t.crewsNameLabel),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(labelText: t.crewsDescriptionLabel),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.matchingConfirmAssign),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    try {
      await createCrew(ref, name: name, description: descCtrl.text.trim());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _deleteTeam(CrewModel crew) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.crewsDeleteTeam),
        content: Text(t.crewsDeleteConfirm(crew.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.matchingRemove),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await deleteCrew(ref, crewId: crew.id);
      if (mounted) setState(() => _selectedId = null);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _addMember(CrewModel crew) async {
    final t = AppLocalizations.of(context);
    final workers = await ref.read(
      adminWorkersProvider(const WorkerFilters()).future,
    );
    final memberIds = crew.members.map((m) => m.workerId).toSet();
    final candidates =
        workers.where((w) => !memberIds.contains(w.id)).toList();
    if (candidates.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.crewsNoWorkersToAdd)),
        );
      }
      return;
    }
    final searchCtrl = TextEditingController();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            final q = searchCtrl.text.trim().toLowerCase();
            final filtered = q.isEmpty
                ? candidates
                : candidates
                    .where((w) => w.name.toLowerCase().contains(q))
                    .toList();
            return AlertDialog(
              title: Text(t.crewsAddMember),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchCtrl,
                      decoration: InputDecoration(hintText: t.search),
                      onChanged: (_) => setLocal(() {}),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 280,
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final w = filtered[i];
                          return ListTile(
                            title: Text(w.name),
                            subtitle: Text(w.available ? t.available : t.unavailable),
                            onTap: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              Navigator.pop(ctx);
                              try {
                                await addCrewMember(
                                  ref,
                                  crewId: crew.id,
                                  workerId: w.id,
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(content: Text('$e')),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(t.actionCancel),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final crewsAsync = ref.watch(crewsProvider);

    return Scaffold(
      appBar: OxAppBar(title: t.crewsTitle),
      body: crewsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(t.errorLoadCrews(e.toString())),
          ),
        ),
        data: (crews) {
          if (crews.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      t.crewsEmpty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _createTeam,
                      icon: const Icon(Icons.add),
                      label: Text(t.crewsNewTeam),
                    ),
                  ],
                ),
              ),
            );
          }

          final selected = _selectedCrew(crews);

          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              final list = _CrewListPane(
                crews: crews,
                selectedId: selected.id,
                onSelect: (id) => setState(() => _selectedId = id),
                onNewTeam: _createTeam,
              );
              final detail = _CrewDetailPane(
                crew: selected,
                onDelete: () => _deleteTeam(selected),
                onAddMember: () => _addMember(selected),
                onRemoveMember: (workerId) async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await removeCrewMember(
                      ref,
                      crewId: selected.id,
                      workerId: workerId,
                    );
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(SnackBar(content: Text('$e')));
                  }
                },
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 300, child: list),
                    const VerticalDivider(width: 1),
                    Expanded(child: detail),
                  ],
                );
              }
              return Column(
                children: [
                  SizedBox(height: 200, child: list),
                  const Divider(height: 1),
                  Expanded(child: detail),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _CrewListPane extends StatelessWidget {
  const _CrewListPane({
    required this.crews,
    required this.selectedId,
    required this.onSelect,
    required this.onNewTeam,
  });

  final List<CrewModel> crews;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onNewTeam;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: FilledButton.icon(
            onPressed: onNewTeam,
            icon: const Icon(Icons.group_add_outlined),
            label: Text(t.crewsNewTeam),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: crews.length,
            itemBuilder: (_, i) {
              final c = crews[i];
              final sel = c.id == selectedId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: sel
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : AppColors.surface2,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onSelect(c.id),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: sel ? AppColors.primary : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.crewsMemberCount(c.memberCount),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CrewDetailPane extends StatelessWidget {
  const _CrewDetailPane({
    required this.crew,
    required this.onDelete,
    required this.onAddMember,
    required this.onRemoveMember,
  });

  final CrewModel crew;
  final VoidCallback onDelete;
  final VoidCallback onAddMember;
  final Future<void> Function(String workerId) onRemoveMember;

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'W';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                crew.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: t.crewsDeleteTeam,
            ),
          ],
        ),
        if (crew.description != null && crew.description!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            crew.description!,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 16),
        OxCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.crewsMembersSection,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onAddMember,
                    icon: const Icon(Icons.person_add_alt_1, size: 18),
                    label: Text(t.crewsAddMember),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (crew.members.isEmpty)
                Text(
                  t.crewsNoMembers,
                  style: const TextStyle(color: AppColors.textSecondary),
                )
              else
                ...crew.members.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.surface2,
                          backgroundImage: m.avatarUrl != null &&
                                  m.avatarUrl!.isNotEmpty
                              ? NetworkImage(m.avatarUrl!)
                              : null,
                          child: m.avatarUrl == null || m.avatarUrl!.isEmpty
                              ? Text(
                                  _initials(m.workerName),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            m.workerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => onRemoveMember(m.workerId),
                          icon: const Icon(Icons.remove_circle_outline),
                          tooltip: t.matchingRemove,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
