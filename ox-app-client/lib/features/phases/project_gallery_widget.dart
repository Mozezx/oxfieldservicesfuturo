import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_badge.dart';
import 'evidence_media.dart';
import 'phase_provider.dart';

class ProjectPhaseGalleryInput {
  const ProjectPhaseGalleryInput({
    required this.id,
    required this.name,
    required this.order,
    required this.evidences,
  });

  final String id;
  final String name;
  final int order;
  final List<EvidenceModel> evidences;
}

class _UnifiedEvidenceItem {
  const _UnifiedEvidenceItem({
    required this.id,
    required this.url,
    required this.type,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.phaseId,
    this.phaseName,
    this.phaseOrder,
  });

  final String id;
  final String url;
  final String type;
  final DateTime createdAt;
  final double? latitude;
  final double? longitude;
  final String? phaseId;
  final String? phaseName;
  final int? phaseOrder;
}

class ProjectGalleryWidget extends ConsumerStatefulWidget {
  const ProjectGalleryWidget({
    super.key,
    required this.projectId,
    this.phases = const [],
    this.showSectionTitle = true,
  });

  final String projectId;
  final List<ProjectPhaseGalleryInput> phases;
  final bool showSectionTitle;

  @override
  ConsumerState<ProjectGalleryWidget> createState() =>
      _ProjectGalleryWidgetState();
}

class _ProjectGalleryWidgetState extends ConsumerState<ProjectGalleryWidget> {
  String? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final evidencesAsync =
        ref.watch(projectDirectEvidencesProvider(widget.projectId));

    return evidencesAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: colors.accent),
      ),
      error: (e, _) => Text(
        'Erro ao carregar evidências: $e',
        style: TextStyle(color: colors.error),
      ),
      data: (directEvidences) {
        final unified = _buildUnified(directEvidences, widget.phases);
        final availableFilters = _buildFilters(unified);
        final selected = availableFilters.contains(_selectedFilter)
            ? _selectedFilter
            : (availableFilters.isEmpty ? null : availableFilters.first);
        final filtered = _applyFilter(unified, selected);

        final noPhases = widget.phases.isEmpty;
        if (filtered.isEmpty && noPhases && directEvidences.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.divider),
            ),
            child: Column(
              children: [
                Icon(LucideIcons.image,
                    color: colors.textDisabled, size: 40),
                const SizedBox(height: 8),
                Text(
                  'Nenhuma foto ainda',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'O prestador ainda nao enviou evidencias do servico.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showSectionTitle) ...[
              Text(
                'GALERIA DO PROJETO',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (availableFilters.length > 1) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: availableFilters.map((filter) {
                  final isSelected = selected == filter;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: OxBadge(
                      label: _filterLabel(filter),
                      status: isSelected
                          ? OxBadgeStatus.inProgress
                          : OxBadgeStatus.neutral,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
            if (filtered.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.divider),
                ),
                child: Text(
                  'Nenhuma evidencia para este filtro.',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final ev = filtered[i];
                  return GestureDetector(
                    onTap: () {
                      final q = <String, String>{
                        'url': ev.url,
                        'type': ev.type,
                      };
                      if (ev.phaseId == null) {
                        q['projectId'] = widget.projectId;
                      }
                      if (ev.latitude != null) {
                        q['lat'] = ev.latitude!.toString();
                      }
                      if (ev.longitude != null) {
                        q['lng'] = ev.longitude!.toString();
                      }
                      context.push(
                        Uri(path: '/evidence/${ev.id}', queryParameters: q)
                            .toString(),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: EvidenceThumbnail(
                        evidence: EvidenceModel(
                          id: ev.id,
                          url: ev.url,
                          type: ev.type,
                          projectId: ev.phaseId == null ? widget.projectId : null,
                          latitude: ev.latitude,
                          longitude: ev.longitude,
                          capturedAt: ev.createdAt,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  List<_UnifiedEvidenceItem> _buildUnified(
    List<ProjectEvidenceModel> direct,
    List<ProjectPhaseGalleryInput> phases,
  ) {
    final all = <_UnifiedEvidenceItem>[
      ...direct.map(
        (e) => _UnifiedEvidenceItem(
          id: e.id,
          url: e.url,
          type: e.type,
          createdAt: e.capturedAt ??
              e.uploadedAt ??
              DateTime.fromMillisecondsSinceEpoch(0),
          latitude: e.latitude,
          longitude: e.longitude,
        ),
      ),
    ];

    for (final phase in phases) {
      for (final ev in phase.evidences) {
        all.add(
          _UnifiedEvidenceItem(
            id: ev.id,
            url: ev.url,
            type: ev.type,
            createdAt: ev.capturedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
            latitude: ev.latitude,
            longitude: ev.longitude,
            phaseId: phase.id,
            phaseName: phase.name,
            phaseOrder: phase.order,
          ),
        );
      }
    }

    all.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return all;
  }

  List<String> _buildFilters(List<_UnifiedEvidenceItem> items) {
    if (items.isEmpty) return const ['all'];
    final phaseFilters = items
        .where((e) => e.phaseId != null)
        .map((e) => 'phase:${e.phaseId}')
        .toSet()
        .toList();
    phaseFilters.sort();
    final hasDirect = items.any((e) => e.phaseId == null);
    return ['all', if (hasDirect) 'direct', ...phaseFilters];
  }

  List<_UnifiedEvidenceItem> _applyFilter(
    List<_UnifiedEvidenceItem> items,
    String? filter,
  ) {
    if (filter == null || filter == 'all') return items;
    if (filter == 'direct') {
      return items.where((e) => e.phaseId == null).toList();
    }
    if (filter.startsWith('phase:')) {
      final phaseId = filter.substring('phase:'.length);
      return items.where((e) => e.phaseId == phaseId).toList();
    }
    return items;
  }

  String _filterLabel(String filter) {
    if (filter == 'all') return 'Todas';
    if (filter == 'direct') return 'Geral';
    if (!filter.startsWith('phase:')) return filter;
    final phaseId = filter.substring('phase:'.length);
    final idx = widget.phases.indexWhere((p) => p.id == phaseId);
    final phase = idx >= 0 ? widget.phases[idx] : null;
    if (phase == null) return 'Fase';
    return 'Fase ${phase.order}';
  }
}
