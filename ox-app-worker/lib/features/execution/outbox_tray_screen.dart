import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/sync/evidence_sync.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../l10n/app_localizations.dart';

class OutboxTrayScreen extends ConsumerWidget {
  const OutboxTrayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final outboxAsync = ref.watch(outboxItemsProvider);
    return Scaffold(
      appBar: OxAppBar(title: t.outboxTrayTitle),
      body: outboxAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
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
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async {
              ref.invalidate(outboxItemsProvider);
              ref.invalidate(globalOutboxStatusProvider);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final item = items[index];
                return _OutboxTile(item: item);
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
  const _OutboxTile({required this.item});

  final EvidenceOutboxItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final isFailed = item.state == EvidenceOutboxState.failedPermanent;
    final isRetryable = isFailed || item.state == EvidenceOutboxState.retryWait;
    final createdAt = DateFormat('dd/MM HH:mm').format(
      DateTime.fromMillisecondsSinceEpoch(item.createdAtMs),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFailed ? AppColors.error : AppColors.divider,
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
                color: isFailed ? AppColors.error : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${item.actionType.name} · ${item.state.name}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Entidade: ${item.entityId} · Criado: $createdAt',
            style: const TextStyle(
              color: AppColors.textSecondary,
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

