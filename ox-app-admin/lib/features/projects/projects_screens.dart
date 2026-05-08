import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../core/widgets/ox_input.dart';
import '../../l10n/app_localizations.dart';
import '../../core/errors/user_error_message.dart';
import 'projects_provider.dart';

class ProjectsListScreen extends ConsumerStatefulWidget {
  const ProjectsListScreen({super.key});

  @override
  ConsumerState<ProjectsListScreen> createState() => _ProjectsListScreenState();
}

class _ProjectsListScreenState extends ConsumerState<ProjectsListScreen> {
  final _search = TextEditingController();
  String? _status;
  bool _filterNoWorkersOnly = false;
  bool _readRouteQuery = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_readRouteQuery) return;
    _readRouteQuery = true;
    final q = GoRouterState.of(context).uri.queryParameters['noWorkers'];
    if (q == 'true' || q == '1') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _filterNoWorkersOnly = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final filters = ProjectFilters(
      status: _status,
      search: _search.text,
      noAssignments: _filterNoWorkersOnly ? true : null,
      activeOnly: _filterNoWorkersOnly ? true : null,
    );
    final projects = ref.watch(adminProjectsProvider(filters));
    return Scaffold(
      appBar: OxAppBar(title: t.projectsTitle),
      body: RefreshIndicator(
        onRefresh: () async =>
            ref.refresh(adminProjectsProvider(filters).future),
        child: projects.when(
          data: (items) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: OxInput(
                  label: t.search,
                  controller: _search,
                  hint: t.projectsSearchHint,
                  prefixIcon: Icons.search,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    ...[
                      'all',
                      'draft',
                      'matched',
                      'active_escrow',
                      'in_execution',
                      'closed'
                    ].map(
                      (status) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(status),
                          selected: (status == 'all' && _status == null) ||
                              _status == status,
                          onSelected: (_) => setState(() =>
                              _status = status == 'all' ? null : status),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(t.projectsFilterNoWorkers),
                        selected: _filterNoWorkersOnly,
                        onSelected: (v) =>
                            setState(() => _filterNoWorkersOnly = v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: OxCard(
                    onTap: () => context.push('/projects/${item.id}'),
                    child: Row(
                      children: [
                        const Icon(Icons.work_outline, color: AppColors.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.status} - \$${item.budget.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/projects/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final project = ref.watch(adminProjectDetailProvider(id));
    return project.when(
      data: (item) => Scaffold(
        appBar: OxAppBar(title: item.title),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OxCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Text(
                      t.statusLabel(item.status),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.attach_money, color: AppColors.accent),
                      const SizedBox(width: 6),
                      Text(
                        item.budget.toStringAsFixed(2),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (item.location != null && item.location!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.place_outlined,
                            color: AppColors.textSecondary, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.location!,
                            style:
                                const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            OxCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.quickActions,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.group_add_outlined, size: 18),
                        label: Text(t.matchingTitle(item.id)),
                        onPressed: () => context.push('/matching/${item.id}'),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.mail_outline, size: 18),
                        label: Text(t.inviteClient),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: OxAppBar(title: t.projectTitleFallback),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              UserErrorMessage.from(e, Localizations.localeOf(context)),
              style: const TextStyle(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class ProjectCreateScreen extends ConsumerStatefulWidget {
  const ProjectCreateScreen({super.key});

  @override
  ConsumerState<ProjectCreateScreen> createState() =>
      _ProjectCreateScreenState();
}

class _ProjectCreateScreenState extends ConsumerState<ProjectCreateScreen> {
  String _step = 'client';
  bool _unregistered = false;
  final _clientEmail = TextEditingController();
  final _clientName = TextEditingController();
  final _clientPhone = TextEditingController();
  Map<String, dynamic>? _resolvedClient;

  final _title = TextEditingController();
  final _budget = TextEditingController();
  final _location = TextEditingController();
  final _deadline = TextEditingController();
  final List<_PhaseFormRow> _phases = [_PhaseFormRow()];
  bool _submitNow = false;
  bool _saving = false;
  String? _error;

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_deadline.text.trim());
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 20),
    );
    if (picked == null) return;
    setState(() {
      _deadline.text = picked.toIso8601String().split('T').first;
    });
  }

  @override
  void dispose() {
    _clientEmail.dispose();
    _clientName.dispose();
    _clientPhone.dispose();
    _title.dispose();
    _budget.dispose();
    _location.dispose();
    _deadline.dispose();
    super.dispose();
  }

  Future<void> _lookupClient() async {
    final locale = Localizations.localeOf(context);
    if (!_unregistered && _clientEmail.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = {
        if (_unregistered) 'unregistered': true,
        if (!_unregistered) 'email': _clientEmail.text.trim(),
        if (_clientName.text.trim().isNotEmpty) 'name': _clientName.text.trim(),
        if (_clientPhone.text.trim().isNotEmpty)
          'phone': _clientPhone.text.trim(),
      };
      final res = await ref.read(apiClientProvider).dio.post(
            ApiEndpoints.adminClientsLookupOrCreate,
            data: payload,
          );
      _resolvedClient = Map<String, dynamic>.from(res.data as Map);
      _step = 'project';
    } catch (e) {
      _error = UserErrorMessage.from(e, locale);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (_resolvedClient == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = {
        'title': _title.text.trim(),
        'budget': double.tryParse(_budget.text.replaceAll(',', '.')) ?? 0,
        'location': _location.text.trim(),
        if (_deadline.text.trim().isNotEmpty) 'deadline': _deadline.text.trim(),
        'clientId': _resolvedClient!['id'],
        'submit': _submitNow,
        'phases': _phases
            .asMap()
            .entries
            .where((e) => e.value.name.trim().isNotEmpty)
            .map(
              (e) => {
                'name': e.value.name.trim(),
                'order': e.key + 1,
                'amount': e.value.amount,
              },
            )
            .toList(),
      };
      await ref
          .read(apiClientProvider)
          .dio
          .post(ApiEndpoints.projects, data: payload);
      ref.invalidate(adminProjectsProvider(const ProjectFilters()));
      if (mounted) context.pop();
    } catch (e) {
      setState(() =>
          _error = UserErrorMessage.from(e, Localizations.localeOf(context)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final phasesTotal = _phases.fold<double>(0, (sum, p) => sum + p.amount);
    final budgetNum = double.tryParse(_budget.text.replaceAll(',', '.')) ?? 0;
    final phasesWarning =
        _phases.any((p) => p.name.trim().isNotEmpty && p.amount > 0) &&
            (phasesTotal - budgetNum).abs() > 0.01;

    return Scaffold(
      appBar: OxAppBar(title: t.newProject),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StepHeader(step: _step),
          const SizedBox(height: 12),
          if (_step == 'client') ...[
            OxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.clientLabel,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(t.email)),
                      ButtonSegment(value: true, label: Text(t.unregistered)),
                    ],
                    selected: {_unregistered},
                    onSelectionChanged: (s) =>
                        setState(() => _unregistered = s.first),
                  ),
                  const SizedBox(height: 12),
                  if (!_unregistered)
                    OxInput(label: '${t.email} *', controller: _clientEmail),
                  if (!_unregistered) const SizedBox(height: 10),
                  OxInput(label: t.clientName, controller: _clientName),
                  const SizedBox(height: 10),
                  OxInput(label: t.clientPhone, controller: _clientPhone),
                  if (_resolvedClient != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Client: ${_resolvedClient!['name']} (${_resolvedClient!['isNew'] == true ? 'new' : 'existing'})',
                      style: const TextStyle(color: AppColors.accent),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: _saving ? null : _lookupClient,
                      child: Text(_saving ? t.searching : t.searchClient),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_step == 'project') ...[
            OxCard(
              child: Column(
                children: [
                  OxInput(label: t.title, controller: _title),
                  const SizedBox(height: 10),
                  OxInput(label: t.location, controller: _location),
                  const SizedBox(height: 10),
                  OxInput(
                      label: t.budget,
                      controller: _budget,
                      keyboardType: TextInputType.number),
                  const SizedBox(height: 10),
                  OxInput(
                    label: t.deadline,
                    controller: _deadline,
                    readOnly: true,
                    suffixIcon: Icons.calendar_month_outlined,
                    onSuffixPressed: _pickDeadline,
                    onTap: _pickDeadline,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step = 'client'),
                    child: Text(t.back),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => setState(() => _step = 'phases'),
                    child: Text(t.next),
                  ),
                ),
              ],
            ),
          ],
          if (_step == 'phases') ...[
            OxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.phases,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  ..._phases.asMap().entries.map((entry) {
                    final i = entry.key;
                    final phase = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text('${i + 1}.',
                              style: const TextStyle(
                                  color: AppColors.textSecondary)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              initialValue: phase.name,
                              decoration:
                                  InputDecoration(labelText: t.phaseName),
                              onChanged: (v) => phase.name = v,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 110,
                            child: TextFormField(
                              initialValue: phase.amount.toStringAsFixed(0),
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: t.amount),
                              onChanged: (v) => phase.amount =
                                  double.tryParse(v.replaceAll(',', '.')) ?? 0,
                            ),
                          ),
                          if (_phases.length > 1)
                            IconButton(
                              onPressed: () => setState(() {
                                _phases.removeAt(i);
                                for (var idx = 0; idx < _phases.length; idx++) {
                                  _phases[idx].order = idx + 1;
                                }
                              }),
                              icon: const Icon(Icons.delete_outline,
                                  color: AppColors.error),
                            ),
                        ],
                      ),
                    );
                  }),
                  if (phasesWarning)
                    Text(
                      t.phasesTotalDiffers(
                          '\$${phasesTotal.toStringAsFixed(2)}',
                          '\$${budgetNum.toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: AppColors.warning, fontSize: 12),
                    ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() =>
                        _phases.add(_PhaseFormRow(order: _phases.length + 1))),
                    icon: const Icon(Icons.add_circle_outline),
                    label: Text(t.addPhase),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step = 'project'),
                    child: Text(t.back),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => setState(() => _step = 'review'),
                    child: Text(t.next),
                  ),
                ),
              ],
            ),
          ],
          if (_step == 'review') ...[
            OxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.review,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  _ReviewRow(
                      label: t.email,
                      value: _resolvedClient?['email']?.toString() ?? ''),
                  _ReviewRow(label: t.title, value: _title.text),
                  _ReviewRow(label: t.location, value: _location.text),
                  _ReviewRow(
                      label: t.budget,
                      value: '\$${budgetNum.toStringAsFixed(2)}'),
                  if (_deadline.text.trim().isNotEmpty)
                    _ReviewRow(label: t.deadline, value: _deadline.text.trim()),
                  const SizedBox(height: 8),
                  Text(t.phases,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(height: 4),
                  ..._phases.where((p) => p.name.trim().isNotEmpty).map((p) => Text(
                      '${p.order}. ${p.name} - \$${p.amount.toStringAsFixed(2)}')),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _submitNow,
                    onChanged: (v) => setState(() => _submitNow = v),
                    title: Text(t.createAndSubmit),
                    subtitle: Text(t.disabledSaveDraft),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step = 'phases'),
                    child: Text(t.back),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving
                        ? t.creating
                        : (_submitNow ? t.createSubmit : t.saveDraft)),
                  ),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
        ],
      ),
    );
  }
}

class _PhaseFormRow {
  _PhaseFormRow({int? order}) : order = order ?? 1;
  String name = '';
  double amount = 0;
  int order;
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});
  final String step;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final steps = [t.stepClient, t.stepProject, t.stepPhases, t.stepReview];
    final current = steps.indexOf(step);
    return Row(
      children: steps.asMap().entries.map((entry) {
        final i = entry.key;
        final label = entry.value;
        final done = i < current;
        final active = i == current;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? AppColors.accent
                      : (active ? AppColors.surface2 : AppColors.surface),
                  border: Border.all(
                      color: active ? AppColors.accent : AppColors.divider),
                ),
                alignment: Alignment.center,
                child: Text(
                  done ? '✓' : '${i + 1}',
                  style: TextStyle(
                    color: done ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: active
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              '$label:',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
