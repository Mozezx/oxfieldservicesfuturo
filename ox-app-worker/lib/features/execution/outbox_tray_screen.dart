import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/sync/evidence_sync.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../l10n/app_localizations.dart';

class OutboxTrayScreen extends ConsumerWidget {
  const OutboxTrayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    final outboxAsync = ref.watch(outboxItemsProvider);
    final liveProgress = ref.watch(outboxUploadProgressProvider);
    return Scaffold(
      appBar: OxAppBar(title: t.outboxTrayTitle),
      body: outboxAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Text(
            e.toString(),
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Text(
                t.pendingActions(0),
                style: TextStyle(color: ox.textMuted),
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(outboxItemsProvider);
              ref.invalidate(globalOutboxStatusProvider);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final item = items[index];
                return _OutboxTile(
                  item: item,
                  allItems: items,
                  liveProgress: liveProgress,
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemCount: items.length,
            ),
          );
        },
      ),
    );
  }
}

class _OutboxTile extends ConsumerWidget {
  const _OutboxTile({
    required this.item,
    required this.allItems,
    required this.liveProgress,
  });

  final EvidenceOutboxItem item;
  final List<EvidenceOutboxItem> allItems;
  final Map<String, double> liveProgress;

  String _actionLabel(EvidenceOutboxActionType type) {
    return switch (type) {
      EvidenceOutboxActionType.uploadPhoto => 'Foto',
      EvidenceOutboxActionType.uploadVideo => 'Vídeo',
      EvidenceOutboxActionType.uploadProjectPhoto => 'Foto do projeto',
      EvidenceOutboxActionType.uploadProjectVideo => 'Vídeo do projeto',
      EvidenceOutboxActionType.uploadProjectDocument => 'Documento',
      EvidenceOutboxActionType.submitUnderReview => 'Enviar revisão',
      EvidenceOutboxActionType.startPhase => 'Iniciar fase',
      EvidenceOutboxActionType.toolCheckout => 'Retirar ferramenta',
      EvidenceOutboxActionType.toolReturn => 'Devolver ferramenta',
      EvidenceOutboxActionType.evidenceComment => 'Comentário',
      EvidenceOutboxActionType.phaseSignature => 'Assinatura',
    };
  }

  String _stateLabel(EvidenceOutboxState state) {
    return switch (state) {
      EvidenceOutboxState.pending => 'Na fila',
      EvidenceOutboxState.inProgress => 'Enviando…',
      EvidenceOutboxState.retryWait => 'Aguardando nova tentativa',
      EvidenceOutboxState.failedPermanent => 'Falhou',
      EvidenceOutboxState.completed => 'Concluído',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    final isFailed = item.state == EvidenceOutboxState.failedPermanent;
    final isRetryable =
        isFailed || item.state == EvidenceOutboxState.retryWait;
    final createdAt = DateFormat('dd/MM HH:mm').format(
      DateTime.fromMillisecondsSinceEpoch(item.createdAtMs),
    );
    final showProgress = outboxItemShowsProgress(item);
    final progressValue = resolveOutboxItemProgress(
      item: item,
      all: allItems,
      liveProgress: liveProgress,
    );
    final progressPercent = progressValue != null
        ? (progressValue * 100).round().clamp(0, 100)
        : null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ox.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFailed ? AppColors.error : ox.surface3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isFailed ? LucideIcons.circleAlert : LucideIcons.clock3,
                size: 16,
                color: isFailed ? AppColors.error : ox.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_actionLabel(item.actionType)} · ${_stateLabel(item.state)}',
                  style: TextStyle(
                    color: ox.textStrong,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
          if (showProgress) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 5,
                backgroundColor: ox.surface3,
                color: AppColors.primary,
              ),
            ),
            if (progressPercent != null) ...[
              const SizedBox(height: 4),
              Text(
                '$progressPercent%',
                style: TextStyle(
                  color: ox.textMuted,
                  fontSize: 11,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ],
          const SizedBox(height: 6),
          Text(
            'Entidade: ${item.entityId} · Criado: $createdAt',
            style: TextStyle(
              color: ox.textMuted,
              fontSize: 12,
              fontFamily: 'Inter',
            ),
          ),
          if ((item.lastError ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.lastError!,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12,
                fontFamily: 'Inter',
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (isRetryable)
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(evidenceSyncServiceProvider)
                        .retryItem(item.id);
                    ref.invalidate(outboxItemsProvider);
                  },
                  child: Text(t.outboxRetry),
                ),
              TextButton(
                onPressed: () async {
                  await ref
                      .read(evidenceSyncServiceProvider)
                      .discardItem(item.id);
                  ref.invalidate(outboxItemsProvider);
                },
                child: Text(t.outboxDiscard),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
