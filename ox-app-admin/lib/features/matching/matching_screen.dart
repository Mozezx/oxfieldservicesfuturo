import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../l10n/app_localizations.dart';
import '../assignments/assignments_provider.dart';
import '../crews/crews_provider.dart';
import '../projects/projects_provider.dart';
import 'matching_provider.dart';

class MatchingScreen extends ConsumerWidget {
  const MatchingScreen({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final project = ref.watch(adminProjectDetailProvider(projectId));
    final assignments = ref.watch(projectAssignmentsProvider(projectId));

    return Scaffold(
      appBar: OxAppBar(title: t.matchingTitle(projectId)),
      body: project.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (p) => _MatchingBody(
          projectId: projectId,
          project: p,
          assignmentsAsync: assignments,
        ),
      ),
    );
  }
}

class _MatchingBody extends ConsumerStatefulWidget {
  const _MatchingBody({
    required this.projectId,
    required this.project,
    required this.assignmentsAsync,
  });

  final String projectId;
  final AdminProject project;
  final AsyncValue<List<AssignmentModel>> assignmentsAsync;

  @override
  ConsumerState<_MatchingBody> createState() => _MatchingBodyState();
}

class _MatchingBodyState extends ConsumerState<_MatchingBody> {
  int _addMode = 0;
  String? _selectedCrewId;
  String? _crewAssignRole;

  static bool _workStarted(AdminProject p) =>
      p.phases.any((ph) => ph.status != 'pending');

  static bool _hasLead(List<AssignmentModel> list) =>
      list.any((a) => a.role == 'lead_worker');

  String _roleLabel(AppLocalizations t, String role) {
    switch (role) {
      case 'lead_worker':
        return t.matchingRoleLead;
      case 'supervisor':
        return t.matchingRoleSupervisor;
      case 'field_worker':
      default:
        return t.matchingRoleField;
    }
  }

  Future<void> _showAssignRoleDialog({
    required MatchingCandidate candidate,
    required String defaultRole,
  }) async {
    final context = this.context;
    final t = AppLocalizations.of(context);
    final roles = ['lead_worker', 'field_worker', 'supervisor'];
    var selected = defaultRole;
    if (!roles.contains(selected)) selected = 'field_worker';

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(t.matchingChooseRole),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return DropdownButton<String>(
                isExpanded: true,
                value: selected,
                items: roles
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(_roleLabel(t, r)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocal(() => selected = v);
                },
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(t.actionCancel),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                try {
                  await assignWorkerToProjectWithRole(
                    ref,
                    projectId: widget.projectId,
                    workerId: candidate.workerId,
                    role: selected,
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$e')),
                    );
                  }
                }
              },
              child: Text(t.matchingConfirmAssign),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmCrewAssign({
    required String crewId,
    required String role,
  }) async {
    final context = this.context;
    final t = AppLocalizations.of(context);
    try {
      final result = await assignCrewToProject(
        ref,
        projectId: widget.projectId,
        crewId: crewId,
        role: role,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.matchingCrewAssignResult(
              result.assigned.length,
              result.skippedDuplicate.length,
              result.skippedUnavailable.length,
            ),
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    }
  }

  Widget _buildCrewSection(AppLocalizations t, bool hasLead) {
    final defaultRole = hasLead ? 'field_worker' : 'lead_worker';

    return ref.watch(crewsProvider).when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(
            t.errorLoadCrews(e.toString()),
            style: const TextStyle(color: AppColors.error),
          ),
          data: (crews) {
            if (crews.isEmpty) {
              return Text(
                t.matchingCrewEmptyHint,
                style: const TextStyle(color: AppColors.textSecondary),
              );
            }

            final effectiveId = (_selectedCrewId != null &&
                    crews.any((c) => c.id == _selectedCrewId))
                ? _selectedCrewId!
                : crews.first.id;

            final roles = ['lead_worker', 'field_worker', 'supervisor'];
            var role = _crewAssignRole ?? defaultRole;
            if (!roles.contains(role)) role = defaultRole;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...crews.map((c) {
                  return RadioListTile<String>(
                    value: c.id,
                    groupValue: effectiveId,
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCrewId = v);
                    },
                    title: Text(c.name),
                    subtitle: Text(
                      '${t.crewsMemberCount(c.memberCount)} · ${c.memberPreviewNames()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    contentPadding: EdgeInsets.zero,
                  );
                }),
                const SizedBox(height: 8),
                Text(
                  t.matchingRoleForAll,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButton<String>(
                  isExpanded: true,
                  value: role,
                  items: roles
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(_roleLabel(t, r)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _crewAssignRole = v);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _confirmCrewAssign(
                    crewId: effectiveId,
                    role: role,
                  ),
                  child: Text(t.matchingConfirmAssign),
                ),
              ],
            );
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final workStarted = _workStarted(widget.project);
    final closed = widget.project.status == 'closed';

    return widget.assignmentsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (assignmentList) {
        final hasLead = _hasLead(assignmentList);
        final canChangeAssignments = !closed && !workStarted;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (closed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  t.matchingClosedProject,
                  style: const TextStyle(color: AppColors.warning),
                ),
              ),
            if (workStarted && !closed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  t.matchingTeamLocked,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            Text(
              t.matchingCurrentTeam,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (assignmentList.isEmpty)
              const Text(
                '—',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...assignmentList.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OxCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.surface2,
                          backgroundImage: a.workerAvatarUrl != null &&
                                  a.workerAvatarUrl!.isNotEmpty
                              ? NetworkImage(a.workerAvatarUrl!)
                              : null,
                          child: a.workerAvatarUrl == null ||
                                  a.workerAvatarUrl!.isEmpty
                              ? Text(
                                  _initials(a.workerName),
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.workerName,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _roleLabel(t, a.role),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canChangeAssignments)
                          TextButton(
                            onPressed: () async {
                              try {
                                await unassignWorkerFromProject(
                                  ref,
                                  projectId: widget.projectId,
                                  workerId: a.workerId,
                                );
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('$e')),
                                  );
                                }
                              }
                            },
                            child: Text(t.matchingRemove),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              t.matchingAddWorker,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (!canChangeAssignments)
              Text(
                closed
                    ? t.matchingClosedProject
                    : workStarted
                        ? t.matchingTeamLocked
                        : '',
                style: const TextStyle(color: AppColors.textSecondary),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment<int>(
                        value: 0,
                        label: Text(t.matchingTabIndividual),
                        icon: const Icon(Icons.person_outline, size: 18),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        label: Text(t.matchingTabCrew),
                        icon: const Icon(Icons.groups_outlined, size: 18),
                      ),
                    ],
                    selected: {_addMode},
                    onSelectionChanged: (Set<int> next) {
                      setState(() => _addMode = next.first);
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_addMode == 0)
                    ref.watch(matchingCandidatesProvider(widget.projectId)).when(
                          data: (items) {
                            if (items.isEmpty) {
                              return const Text(
                                '—',
                                style: TextStyle(color: AppColors.textSecondary),
                              );
                            }
                            return Column(
                              children: items.map((c) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.name),
                                  subtitle: Text(
                                    '${t.ratingLabel(c.rating.toStringAsFixed(1))} · ${c.available ? '✓' : '—'}',
                                  ),
                                  trailing: FilledButton(
                                    onPressed: c.workerId.isEmpty
                                        ? null
                                        : () => _showAssignRoleDialog(
                                              candidate: c,
                                              defaultRole: hasLead
                                                  ? 'field_worker'
                                                  : 'lead_worker',
                                            ),
                                    child: Text(t.assign),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                          loading: () => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          error: (e, _) => Text(
                            t.errorLoadMatching(e.toString()),
                            style: const TextStyle(color: AppColors.error),
                          ),
                        )
                  else
                    _buildCrewSection(t, hasLead),
                ],
              ),
          ],
        );
      },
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
