import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_provider.dart';
import 'tools_provider.dart';

class ToolDetailScreen extends ConsumerWidget {
  const ToolDetailScreen({super.key, required this.toolId});

  final String toolId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final toolAsync = ref.watch(toolDetailProvider(toolId));
    final workerAsync = ref.watch(workerProfileProvider);
    final myWorkerId = workerAsync.valueOrNull?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.toolsDetailTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: toolAsync.when(
        data: (tool) {
          final co = tool.activeCheckout;
          final status = co?.status;

          final iHaveCheckedOut = myWorkerId != null &&
              co != null &&
              co.workerId == myWorkerId &&
              status == kToolCheckoutCheckedOut;
          final iHavePending = myWorkerId != null &&
              co != null &&
              co.workerId == myWorkerId &&
              status == kToolCheckoutReturnPending;

          final busyOther = co != null &&
              myWorkerId != null &&
              co.workerId != myWorkerId;
          final free = co == null;

          String statusDescription() {
            if (free) return t.toolsAvailable;
            if (iHaveCheckedOut) return t.toolsYouHave;
            if (iHavePending) return t.toolsReturnAlreadyPendingTitle;
            if (busyOther) {
              if (status == kToolCheckoutReturnPending) {
                return t.toolsPendingHandoff(co.holderName);
              }
              return t.toolsInUseBy(co.holderName);
            }
            return '';
          }

          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async {
              ref.invalidate(toolDetailProvider(toolId));
              ref.invalidate(workerProfileProvider);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: tool.imageUrl != null && tool.imageUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: tool.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  Container(color: AppColors.primary),
                              errorWidget: (_, __, ___) => Container(
                                color: AppColors.primary,
                                child: const Icon(Icons.build_outlined,
                                    size: 64),
                              ),
                            )
                          : Container(
                              color: AppColors.primary,
                              child: const Icon(Icons.build_outlined, size: 64),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tool.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${t.toolsCategory}: ${tool.category.name}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    statusDescription(),
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (iHavePending) ...[
                    const SizedBox(height: 12),
                    Text(
                      t.toolsReturnAlreadyPendingBody,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (iHaveCheckedOut) ...[
                    Text(
                      t.toolsAdminConfirmsReturnBody,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        try {
                          await returnToolCheckout(ref, tool.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.toolsReturnRequestRecorded)),
                            );
                            context.pop();
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('$e')),
                            );
                          }
                        }
                      },
                      child: Text(t.toolsRequestReturn),
                    ),
                  ] else if (free)
                    FilledButton(
                      onPressed: () async {
                        try {
                          await requestToolCheckout(ref, tool.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.toolsRequest)),
                            );
                            context.pop();
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('$e')),
                            );
                          }
                        }
                      },
                      child: Text(t.toolsRequest),
                    )
                  else if (busyOther)
                    FilledButton(
                      onPressed: null,
                      child: Text(t.toolsUnavailable),
                    ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${t.toolsLoadError}: $e')),
      ),
    );
  }
}
