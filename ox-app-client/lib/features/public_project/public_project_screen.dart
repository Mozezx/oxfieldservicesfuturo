import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_badge.dart';
import '../../core/widgets/ox_button.dart';
import '../../core/widgets/ox_cached_network_image.dart';
import '../../core/widgets/ox_input.dart';
import '../../features/phases/evidence_media.dart';
import '../../features/phases/phase_provider.dart';
import '../../l10n/app_localizations.dart';
import 'public_project_models.dart';
import 'public_project_repository.dart';

String _normalizePhaseStatus(String status) {
  switch (status) {
    case 'evidence_uploaded':
    case 'under_review':
      return 'in_progress';
    case 'validated':
      return 'completed';
    default:
      return status;
  }
}

OxBadgeStatus _phaseBadgeStatus(String status) {
  final s = _normalizePhaseStatus(status);
  switch (s) {
    case 'completed':
      return OxBadgeStatus.active;
    case 'in_progress':
      return OxBadgeStatus.inProgress;
    default:
      return OxBadgeStatus.neutral;
  }
}

String _phaseStatusLabel(AppLocalizations l, String status) {
  final s = _normalizePhaseStatus(status);
  switch (s) {
    case 'completed':
      return l.phaseStatusValidated;
    case 'in_progress':
      return l.phaseStatusInProgress;
    default:
      return l.phaseStatusPending;
  }
}

String _projectStatusLabel(AppLocalizations l, String status) {
  switch (status) {
    case 'draft':
      return l.statusDraft;
    case 'in_execution':
      return l.statusInExecution;
    case 'closed':
      return l.statusClosed;
    case 'matched':
      return l.statusMatched;
    case 'contract_signed':
      return l.statusContractSigned;
    case 'active_escrow':
      return l.statusActiveEscrow;
    case 'closing':
      return l.statusClosing;
    case 'rejected':
      return l.statusRejected;
    default:
      return l.statusAwaitingMatch;
  }
}

class PublicProjectScreen extends ConsumerStatefulWidget {
  const PublicProjectScreen({super.key, required this.token});

  /// Token assinado (`projectId.sig`) como na URL do portal web.
  final String token;

  @override
  ConsumerState<PublicProjectScreen> createState() =>
      _PublicProjectScreenState();
}

class _PublicProjectScreenState extends ConsumerState<PublicProjectScreen> {
  PublicProjectViewDto? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dto = await ref
          .read(publicProjectRepositoryProvider)
          .getPublicProject(widget.token);
      if (!mounted) return;
      setState(() {
        _data = dto;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _onCommentAdded(String phaseId, PublicPhaseCommentDto created) {
    final d = _data;
    if (d == null) return;
    setState(() {
      _data = PublicProjectViewDto(
        title: d.title,
        status: d.status,
        organizationName: d.organizationName,
        organizationLogo: d.organizationLogo,
        clientDisplayName: d.clientDisplayName,
        phases: d.phases.map((p) {
          if (p.id != phaseId) return p;
          return PublicPhaseDto(
            id: p.id,
            name: p.name,
            status: p.status,
            order: p.order,
            evidences: p.evidences,
            comments: [...p.comments, created],
          );
        }).toList(),
        pendingInvoices: d.pendingInvoices,
      );
    });
  }

  void _openCommentSheet(BuildContext context, PublicPhaseDto phase) {
    final l = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    var busy = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              Future<void> submit() async {
                final name = nameCtrl.text.trim();
                final body = bodyCtrl.text.trim();
                if (name.isEmpty || body.isEmpty) return;
                setModalState(() => busy = true);
                try {
                  final repo = ref.read(publicProjectRepositoryProvider);
                  final created = await repo.postPhaseComment(
                    token: widget.token,
                    phaseId: phase.id,
                    authorName: name,
                    body: body,
                  );
                  if (!context.mounted) return;
                  _onCommentAdded(phase.id, created);
                  Navigator.pop(context);
                } catch (_) {
                  setModalState(() => busy = false);
                }
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.publicProjectCommentSheetTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OxInput(
                    controller: nameCtrl,
                    label: l.publicProjectCommentNameLabel,
                    hint: '',
                  ),
                  const SizedBox(height: 12),
                  OxInput(
                    controller: bodyCtrl,
                    label: l.publicProjectCommentBodyLabel,
                    hint: '',
                    maxLines: 4,
                  ),
                  const SizedBox(height: 16),
                  OxButton(
                    label: l.publicProjectCommentSubmit,
                    isLoading: busy,
                    onPressed: busy ? null : submit,
                    fullWidth: true,
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final session = Supabase.instance.client.auth.currentSession;
    context.go(session != null ? '/home' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: OxAppBar(
        title: l.projectDetailTitle,
        leading: IconButton(
          icon: const Icon(LucideIcons.x),
          onPressed: () => _leave(context),
        ),
      ),
      body: _buildBody(l),
    );
  }

  Widget _buildBody(AppLocalizations l) {
    final colors = context.colors;
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: colors.accent),
      );
    }
    if (_error != null || _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l.publicProjectInvalidLink,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.error),
              ),
              const SizedBox(height: 16),
              OxButton(
                label: l.redeemRetry,
                onPressed: _fetch,
                fullWidth: true,
              ),
            ],
          ),
        ),
      );
    }

    final data = _data!;
    final phases = [...data.phases]..sort((a, b) => a.order.compareTo(b.order));
    final completed =
        phases.where((p) => _normalizePhaseStatus(p.status) == 'completed').length;
    final progressPct = phases.isEmpty
        ? 0
        : ((completed / phases.length) * 100).round();

    final currency = NumberFormat.simpleCurrency(name: 'EUR');

    return RefreshIndicator(
      color: colors.accent,
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Header(
            title: data.title,
            clientDisplayName: data.clientDisplayName,
            organizationName: data.organizationName,
            organizationLogo: data.organizationLogo,
            projectBadgeLabel: _projectStatusLabel(l, data.status),
            projectBadgeStatus: projectStatusToBadge(data.status),
          ),
          const SizedBox(height: 20),
          Text(
            l.publicProjectProgressTitle,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          LinearPercentIndicator(
            lineHeight: 10,
            percent: progressPct / 100,
            progressColor: colors.accent,
            backgroundColor: colors.surface2,
            barRadius: const Radius.circular(8),
          ),
          const SizedBox(height: 8),
          Text(
            l.publicProjectProgressCounts(completed, phases.length),
            style: TextStyle(
              fontSize: 13,
              color: colors.textSecondary,
            ),
          ),
          if (data.pendingInvoices.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              l.publicProjectPendingInvoices,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...data.pendingInvoices.map(
              (inv) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(inv.number),
                  subtitle: inv.dueDate != null
                      ? Text(DateFormat.yMMMd().format(inv.dueDate!))
                      : null,
                  trailing: Text(
                    currency.format(inv.totalAmount),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            l.projectDetailPhasesSection,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              letterSpacing: 0.5,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ...phases.map((phase) => _PhaseCard(
                phase: phase,
                l: l,
                onComment: () => _openCommentSheet(context, phase),
              )),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () => context.push('/register'),
            child: Text(l.publicProjectRegisterCta),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.clientDisplayName,
    required this.organizationName,
    required this.organizationLogo,
    required this.projectBadgeLabel,
    required this.projectBadgeStatus,
  });

  final String title;
  final String clientDisplayName;
  final String? organizationName;
  final String? organizationLogo;
  final String projectBadgeLabel;
  final OxBadgeStatus projectBadgeStatus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final logo = organizationLogo?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (logo != null && logo.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 48, maxWidth: 120),
                  child: OxCachedNetworkImage(
                    imageUrl: logo,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerLeft,
                    placeholderBorderRadius: 6,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (organizationName != null &&
                      organizationName!.trim().isNotEmpty)
                    Text(
                      organizationName!.trim(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    clientDisplayName,
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            OxBadge(label: projectBadgeLabel, status: projectBadgeStatus),
          ],
        ),
      ],
    );
  }
}

class _PhaseCard extends StatelessWidget {
  const _PhaseCard({
    required this.phase,
    required this.l,
    required this.onComment,
  });

  final PublicPhaseDto phase;
  final AppLocalizations l;
  final VoidCallback onComment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    phase.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                OxBadge(
                  label: _phaseStatusLabel(l, phase.status),
                  status: _phaseBadgeStatus(phase.status),
                ),
              ],
            ),
            if (phase.evidences.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: phase.evidences.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final ev = phase.evidences[i];
                    final model = EvidenceModel(
                      id: ev.id,
                      url: ApiEndpoints.resolvePublicMediaUrl(ev.url),
                      type: ev.type,
                    );
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: EvidenceThumbnail(evidence: model),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (phase.comments.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...phase.comments.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.authorName,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        c.body,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OxButton(
                label: l.publicProjectCommentButton,
                variant: OxButtonVariant.secondary,
                fullWidth: false,
                onPressed: onComment,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
