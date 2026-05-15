import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import 'reviews_provider.dart';

class PhaseReviewScreen extends ConsumerStatefulWidget {
  const PhaseReviewScreen({super.key, required this.phaseId});

  final String phaseId;

  @override
  ConsumerState<PhaseReviewScreen> createState() => _PhaseReviewScreenState();
}

class _PhaseReviewScreenState extends ConsumerState<PhaseReviewScreen> {
  final _commentCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(String action) async {
    if (action == 'reject' && _commentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escreva o motivo da rejeição antes de continuar.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(action == 'approve' ? 'Aprovar fase?' : 'Rejeitar fase?'),
        content: Text(action == 'approve'
            ? 'A fase será marcada como concluída e o worker será notificado.'
            : 'A fase será devolvida para o worker corrigir com o seu comentário.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  action == 'approve' ? AppColors.success : AppColors.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action == 'approve' ? 'Aprovar' : 'Rejeitar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.dio.post(
        ApiEndpoints.inspectorReviewPhase(widget.phaseId),
        data: {
          'action': action,
          if (_commentCtrl.text.trim().isNotEmpty)
            'comment': _commentCtrl.text.trim(),
        },
      );

      ref.invalidate(pendingReviewsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(action == 'approve'
                ? 'Fase aprovada com sucesso!'
                : 'Fase devolvida para correção.'),
            backgroundColor:
                action == 'approve' ? AppColors.success : AppColors.warning,
          ),
        );
        context.go('/reviews');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phaseAsync = ref.watch(phaseReviewDetailProvider(widget.phaseId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inspeção de Fase'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.go('/reviews'),
        ),
      ),
      body: phaseAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (phase) => _buildContent(phase),
      ),
    );
  }

  Widget _buildContent(PendingReviewPhase phase) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Cabeçalho ────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phase.project.title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fase ${phase.order}: ${phase.name}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
                if (phase.project.address != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(LucideIcons.mapPin,
                          size: 14, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          phase.project.address!,
                          style: const TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (phase.assignedWorker?.name != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(LucideIcons.hardHat,
                          size: 14, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text(
                        'Worker: ${phase.assignedWorker!.name}',
                        style: const TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 12,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Evidências ───────────────────────────────────────────────────
          _SectionTitle(
            icon: LucideIcons.camera,
            title: 'Evidências (${phase.evidences.length})',
          ),
          const SizedBox(height: 12),
          if (phase.evidences.isEmpty)
            const _EmptySection(label: 'Nenhuma evidência enviada')
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemCount: phase.evidences.length,
              itemBuilder: (_, i) {
                final ev = phase.evidences[i];
                final resolvedUrl =
                    ApiEndpoints.resolvePublicMediaUrl(ev.url);
                return GestureDetector(
                  onTap: () => _showFullscreen(resolvedUrl, ev.isVideo),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: ev.isVideo
                            ? Container(
                                color: AppColors.surface2,
                                child: const Icon(
                                  LucideIcons.playCircle,
                                  size: 36,
                                  color: AppColors.primary,
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: resolvedUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                    color: AppColors.surface2),
                                errorWidget: (_, __, ___) => Container(
                                  color: AppColors.surface2,
                                  child: const Icon(LucideIcons.image,
                                      color: AppColors.textDisabled),
                                ),
                              ),
                      ),
                      if (ev.latitude != null)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(LucideIcons.mapPin,
                                size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 20),

          // ── GPS ──────────────────────────────────────────────────────────
          if (phase.latitude != null && phase.longitude != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.locateFixed,
                      size: 16, color: AppColors.info),
                  const SizedBox(width: 8),
                  Text(
                    'GPS: ${phase.latitude!.toStringAsFixed(5)}, ${phase.longitude!.toStringAsFixed(5)}',
                    style: const TextStyle(
                      color: AppColors.info,
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── Checklist ────────────────────────────────────────────────────
          _SectionTitle(icon: LucideIcons.listChecks, title: 'Checklist'),
          const SizedBox(height: 12),
          if (phase.checklists.isEmpty)
            const _EmptySection(label: 'Sem checklist definido')
          else
            ...phase.checklists.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      item.checked
                          ? LucideIcons.checkSquare
                          : LucideIcons.square,
                      size: 18,
                      color: item.checked
                          ? AppColors.success
                          : AppColors.textDisabled,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: item.checked
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontSize: 14,
                          fontFamily: 'Inter',
                          decoration: item.checked
                              ? null
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                    if (item.requiresPhoto)
                      const Icon(LucideIcons.camera,
                          size: 14, color: AppColors.textTertiary),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),

          // ── Comentário do inspetor ───────────────────────────────────────
          _SectionTitle(
            icon: LucideIcons.messageSquare,
            title: 'Comentário do inspetor',
          ),
          const SizedBox(height: 4),
          const Text(
            'Opcional para aprovação · Obrigatório para rejeição',
            style: TextStyle(
              color: AppColors.textTertiary,
              fontSize: 11,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _commentCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText:
                  'Descreva o que observou ou o motivo da rejeição...',
              hintStyle: TextStyle(color: AppColors.textDisabled),
            ),
          ),
          const SizedBox(height: 28),

          // ── Botões ───────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _submitting
                      ? null
                      : () => _submit('reject'),
                  icon: const Icon(LucideIcons.x, size: 18),
                  label: const Text('Rejeitar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _submitting
                      ? null
                      : () => _submit('approve'),
                  icon: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(LucideIcons.check, size: 18),
                  label: const Text('Aprovar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showFullscreen(String url, bool isVideo) {
    showDialog(
      context: context,
      builder: (_) => Dialog.fullscreen(
        child: Stack(
          children: [
            Center(
              child: isVideo
                  ? const Icon(LucideIcons.video,
                      size: 80, color: Colors.white)
                  : InteractiveViewer(
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.contain,
                      ),
                    ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton(
                    icon: const Icon(LucideIcons.x, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontFamily: 'Inter',
          ),
        ),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textTertiary,
          fontSize: 13,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}
